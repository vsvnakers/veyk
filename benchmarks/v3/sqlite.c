#include "sqlite3.h"
#include <stdio.h>

int main(void) {
  sqlite3 *db = NULL;
  sqlite3_stmt *query = NULL;
  if (sqlite3_open(":memory:", &db) != SQLITE_OK ||
      sqlite3_exec(db,
                   "CREATE TABLE items(k INTEGER PRIMARY KEY, v INTEGER);"
                   "WITH RECURSIVE seq(x) AS (VALUES(1) UNION ALL SELECT x+1 "
                   "FROM seq WHERE x<10000) INSERT INTO items SELECT x, "
                   "(x*7919)%65521 FROM seq;"
                   "CREATE INDEX by_value ON items(v);",
                   NULL, NULL, NULL) != SQLITE_OK ||
      sqlite3_prepare_v2(db, "SELECT SUM(k) FROM items WHERE v BETWEEN ? AND ?",
                         -1, &query, NULL) != SQLITE_OK)
    return 1;
  unsigned sum = 0;
  for (int n = 0; n < 256; ++n) {
    int start = n * 211;
    if (sqlite3_bind_int(query, 1, start) != SQLITE_OK ||
        sqlite3_bind_int(query, 2, start + 4096) != SQLITE_OK ||
        sqlite3_step(query) != SQLITE_ROW)
      return 2;
    sum = sum * 33u + (unsigned)sqlite3_column_int(query, 0);
    if (sqlite3_reset(query) != SQLITE_OK)
      return 3;
  }
  sqlite3_finalize(query);
  sqlite3_close(db);
  printf("%08x\n", sum);
  return 0;
}
