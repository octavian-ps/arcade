#include "../include/symbol-table.h"
#include "../include/utils.h"
#include "../include/object.h"

#include "../include/mempool.h"
#include "../include/memarena.h"

#include <stdlib.h>
#include <string.h>

static inline size_t hashPointer(const char *ptr) {
  // Pointer identity hash – works only for interned strings.
  // Fallback to content hash if pointer not in intern table would be slower;
  // we keep fast path here. Ensure all names are interned via internIdentifier.
  size_t x = (size_t)ptr;
  x ^= x >> 33;
  x *= 0xff51afd7ed558ccdULL;
  x ^= x >> 33;
  x *= 0xc4ceb9fe1a85ec53ULL;
  x ^= x >> 33;
  return x;
}

static inline size_t hashStringContent(const char *s, size_t len) {
  uint32_t h = hashStr(s, len);
  // promote to size_t with same avalanche
  size_t x = h;
  x ^= x >> 33;
  x *= 0xff51afd7ed558ccdULL;
  x ^= x >> 33;
  return x;
}

SymbolTable *createTable(size_t capacity, SymbolTable *parent) {
  SymbolTable *table = poolAlloc(symbolTablePool);
  if (!table) return NULL; 

  table->capacity = capacity;
  table->count = 0;
  table->parent = parent;
  table->fields = NULL;
  table->buckets = calloc(capacity, sizeof(Symbol*)); 

  if (!table->buckets) {
    return NULL;
  }

  return table;
}

SymbolTable *createFieldTable(size_t capacity, SymbolTable *parent) {
  SymbolTable *table = poolAlloc(symbolTablePool);
  if (!table) return NULL;

  if (capacity < 4) capacity = 4;
  table->capacity = capacity;
  table->count = 0;
  table->parent = parent;
  table->buckets = NULL;
  table->fields = malloc(capacity * sizeof(Field));

  if (!table->fields) {
    poolFree(symbolTablePool, table);
    return NULL;
  }

  return table;
}

Symbol *findRootSymbol(SymbolTable *root, const char *name) {
  size_t index = hashPointer(name) & (root->capacity - 1);
  for (Symbol *sym = root->buckets[index]; sym; sym = sym->next)
    if (sym->name == name) return sym;
  return NULL;
}

/* Sets a field that exists. With `add` a missing one is appended. */
static bool setField(SymbolTable *table, char *name, Value value, bool add) {
  uint16_t hint = 0;
  Field *f = findField(table, name, &hint);

  if (f) {
    Value old = f->value;
    f->value = IS_OBJ(value) ? copyValue(value) : value;
    freeValue(old);
    return true;
  }

  if (!add) return false;

  if (table->count == table->capacity) {
    Field *bigger = realloc(table->fields, table->capacity * 2 * sizeof(Field));
    if (!bigger) return true;
    table->fields = bigger;
    table->capacity *= 2;
  }

  table->fields[table->count++] = (Field){ name, IS_OBJ(value) ? copyValue(value) : value };
  return true;
}

void setTableLocal(SymbolTable *table, char *name, Value value) {
  if (table->fields) {
    setField(table, name, value, true);
    return;
  }

  size_t hash = hashPointer(name);
  size_t index = hash & (table->capacity - 1);

  for (Symbol *sym = table->buckets[index]; sym; sym = sym->next) {
    if (sym->name == name) {
      freeValue(sym->value);
      sym->value = IS_OBJ(value) ? copyValue(value) : value;
      return;
    }
  }

  Symbol *newSym = poolAlloc(symbolPool);
  if (!newSym) return;
  newSym->name = name;
  newSym->value = IS_OBJ(value) ? copyValue(value) : value;
  newSym->next = table->buckets[index];
  table->buckets[index] = newSym;
  table->count++;
}

Value getTableLocal(SymbolTable *table, const char *name) {
  if (table->fields) {
    uint16_t hint = 0;
    Field *f = findField(table, name, &hint);
    return f ? f->value : VAL_UNDEF();
  }

  size_t hash = hashPointer(name);
  size_t index = hash & (table->capacity - 1);

  for (Symbol *sym = table->buckets[index]; sym; sym = sym->next)
    if (sym->name == name)
      return sym->value;

  return VAL_UNDEF();
}

bool setTable(SymbolTable *table, char *name, Value value) {
  size_t hash = hashPointer(name);
  
  for (SymbolTable *currTable = table; currTable; currTable = currTable->parent) {
    if (currTable->count == 0) continue;
    if (currTable->fields) {
      if (setField(currTable, name, value, false)) return true;
      continue;
    }
    size_t index = hash & (currTable->capacity - 1); // capacity differs per table
    for (Symbol *sym = currTable->buckets[index]; sym; sym = sym->next) {
      if (sym->name == name) {
        if (!sym->isMutable) return false;
        freeValue(sym->value);
        sym->value = IS_OBJ(value) ? copyValue(value) : value;
        return true;
      }
    }
  }
  
  if (table->fields) {
    setField(table, name, value, true);
    return true;
  }

  size_t index = hash & (table->capacity - 1);
  Symbol *newSym = poolAlloc(symbolPool);
  if (!newSym) return true;

  newSym->name = name;
  newSym->value = IS_OBJ(value) ? copyValue(value) : value;
  newSym->isMutable = true;
  newSym->isReference = false;
  newSym->next = table->buckets[index];
  table->buckets[index] = newSym;
  table->count++;
  return true;
}

void declareTable(SymbolTable *table, char *name, Value value, bool isMutable, bool isReference) {
  size_t hash = hashPointer(name);

  for (SymbolTable *currTable = table; currTable; currTable = currTable->parent) {
    if (currTable->count == 0) continue;
    if (currTable->fields) {
      if (setField(currTable, name, value, false)) return;
      continue;
    }
    size_t index = hash & (currTable->capacity - 1);
    for (Symbol *sym = currTable->buckets[index]; sym; sym = sym->next) {
      if (sym->name == name) {
        freeValue(sym->value);
        sym->value = IS_OBJ(value) ? copyValue(value) : value;
        sym->isMutable = isMutable;
        sym->isReference = isReference;
        return;
      }
    }
  }

  if (table->fields) {
    setField(table, name, value, true);
    return;
  }

  size_t index = hash & (table->capacity - 1);
  Symbol *newSym = poolAlloc(symbolPool);
  if (!newSym) return;

  newSym->name = name;
  newSym->value = IS_OBJ(value) ? copyValue(value) : value;
  newSym->isMutable = isMutable;
  newSym->isReference = isReference;
  newSym->next = table->buckets[index];
  table->buckets[index] = newSym;
  table->count++;
}

Value getTable(SymbolTable *table, const char *name) {
  size_t hash = hashPointer(name);

  for (SymbolTable *currTable = table; currTable; currTable = currTable->parent) {
    if (currTable->count == 0) continue;

    if (currTable->fields) {
      uint16_t hint = 0;
      Field *f = findField(currTable, name, &hint);
      if (f) return f->value;
      continue;
    }

    size_t index = hash & (currTable->capacity - 1);
    Symbol *sym = currTable->buckets[index];
    Symbol *prev = NULL;

    while (sym) {
      if (sym->name == name) {
        if (prev) {
          prev->next = sym->next;
          sym->next = currTable->buckets[index];
          currTable->buckets[index] = sym;
        }
        return sym->value;
      }

      prev = sym;
      sym = sym->next;
    }
  }

  return VAL_UNDEF();
}

/*
void removeSymbol(SymbolTable *table, const char *name) {
  if (table->count == 0) return;

  unsigned long index = hashPointer(name) & (table->capacity - 1);

  Symbol *curr = table->buckets[index];
  Symbol *prev = NULL;

  while (curr) {
    if (curr->name == name) {
      if (prev)
        prev->next = curr->next;
      else
        table->buckets[index] = curr->next;

      freeObject(curr->value);
      poolFree(symbolPool, curr);
      table->count--;

      return;
    }

    prev = curr;
    curr = curr->next;
  }
}
*/
void freeTable(SymbolTable *table) {
  if (!table) return;

  if (table->fields) {
    for (size_t i = 0; i < table->count; i++)
      freeValue(table->fields[i].value);
    free(table->fields);
    table->fields = NULL;
  } else if (table->count > 0) {
    for (size_t i = 0; i < table->capacity; i++) {
      Symbol *sym = table->buckets[i];

      while (sym) {
        Symbol *next = sym->next;
        
        freeValue(sym->value);
        poolFree(symbolPool, sym);

        sym = next;
      }
    }
  }

  free(table->buckets);

  table->parent = NULL;  
  table->buckets = NULL;  
  table->capacity = 0;   
  table->count = 0;

  poolFree(symbolTablePool, table);
}
