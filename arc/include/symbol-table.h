#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include "object.h"
#include "value.h"

typedef struct Symbol {
  char *name;
  Value value;
  bool isMutable;
  bool isReference;
  struct Symbol *next;
} Symbol;

/* Arcade: the variables of one instance, in the order the class declares them. */
typedef struct Field {
  char *name;
  Value value;
} Field;

typedef struct SymbolTable {
  Field *fields; // only for instances, which have no buckets
  Symbol **buckets;
  size_t capacity;
  size_t count;
  struct SymbolTable *parent;
} SymbolTable;

SymbolTable *createTable(size_t capacity, SymbolTable *parent);
bool setTable(SymbolTable *table, char *name, Value value);
void declareTable(SymbolTable *table, char *name, Value value, bool isMutable, bool isReference);
Value getTable(SymbolTable *table, const char *name);
void removeSymbol(SymbolTable *table, const char *name);
void freeTable(SymbolTable *table);

void setTableLocal(SymbolTable *table, char *name, Value value);
Value getTableLocal(SymbolTable *table, const char *name);

SymbolTable *createFieldTable(size_t capacity, SymbolTable *parent);
Symbol *findRootSymbol(SymbolTable *root, const char *name);

/* `hint` remembers per place in the code where the field was found last time. */
static inline Field *findField(SymbolTable *table, const char *name, uint16_t *hint) {
  size_t n = table->count, at = *hint;
  if (__builtin_expect(at < n && table->fields[at].name == name, 1)) return &table->fields[at];
  for (size_t i = 0; i < n; i++)
    if (table->fields[i].name == name) {
      if (i <= UINT16_MAX) *hint = (uint16_t)i;
      return &table->fields[i];
    }
  return NULL;
}

#endif // SYMBOL_TABLE_H
