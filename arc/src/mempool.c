#include "../include/mempool.h"
#include "../include/repl/repl.h"
#include "../include/memarena.h"
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32

#include <malloc.h>

static inline int arcAlignedAlloc(void **ptr, size_t alignment, size_t size) {
  *ptr = _aligned_malloc(size, alignment);
  return (*ptr == NULL) ? -1 : 0;
}

static inline void arcAlignedFree(void *ptr) {
  _aligned_free(ptr);
}

#else 

static inline int arcAlignedAlloc(void **ptr, size_t alignment, size_t size) {
  return posix_memalign(ptr, alignment, size);
}

static inline void arcAlignedFree(void *ptr) {
  free(ptr);
}

#endif // _WIN32

#define POOL_GROWTH_FACTOR 2

MemPool* initPool(size_t objSize) {
  if (objSize == 0) return NULL;
  size_t count = (size_t)POOL_SIZE;
  if (count == 0 || objSize > SIZE_MAX / count) return NULL;

  MemPool* pool = NULL;
  
  if (arcAlignedAlloc((void**)&pool, 64, sizeof(MemPool)) != 0 || !pool)
    return NULL;

  pool->slots = NULL;
  pool->top = 0;
  pool->cap = 0;
  pool->objSize = objSize;
  pool->slabCount = 0;

  return pool;
}

/* Adds a slab as large as everything so far, so big programs stay inside the pool. */
static int _addSlab(MemPool* pool) {
  size_t count = pool->slabCount ? pool->slabCount : (size_t)POOL_SIZE;
  if (count == 0 || pool->objSize > SIZE_MAX / count) return 0;

  size_t newCap = pool->slabCount + count;
  if (newCap > SIZE_MAX / sizeof(void*)) return 0;

  void** slots = realloc(pool->slots, newCap * sizeof(void*));
  if (!slots) return 0;
  pool->slots = slots;
  pool->cap = newCap;

  char* slab = arenaAlloc(poolArena, pool->objSize * count);
  if (!slab) return 0;

  for (size_t i = 0; i < count; i++)
    slots[pool->top++] = slab + (count - 1 - i) * pool->objSize;

  pool->slabCount = newCap;
  return 1;
}

static int _growSlots(MemPool* pool) {
  if (pool->cap > SIZE_MAX / POOL_GROWTH_FACTOR / sizeof(void*)) return 0;
  size_t newCap = pool->cap ? pool->cap * POOL_GROWTH_FACTOR : (size_t)POOL_SIZE;
  void** newSlots = realloc(pool->slots, newCap * sizeof(void*));
  if (!newSlots) return 0;
  pool->slots = newSlots;
  pool->cap = newCap;
  return 1;
}

void* poolAlloc(MemPool* pool) {
  if (MP_UNLIKELY(!pool)) return NULL;
  if (MP_UNLIKELY(pool->top == 0) && !_addSlab(pool)) return NULL;
  return pool->slots[--pool->top];
}

void poolFree(MemPool* pool, void* obj) {
  if (MP_UNLIKELY(!pool || !obj)) return;
  if (MP_UNLIKELY(pool->top >= pool->cap) && !_growSlots(pool)) return;
  pool->slots[pool->top++] = obj;
}

void freePool(MemPool* pool) {
  if (!pool) return;
  free(pool->slots);
  arcAlignedFree(pool);
}
