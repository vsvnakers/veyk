// A grouped scan and sort. No indexes or range predicates from training.
#include "sqlite3.h"
#include <stdio.h>

int main(void) {
  sqlite3 *db = NULL;
  sqlite3_stmt *q = NULL;
  if (sqlite3_open(":memory:", &db) != SQLITE_OK ||
      sqlite3_exec(db,
                   "CREATE TABLE t(k INTEGER,v INTEGER);"
                   "WITH RECURSIVE s(x) AS (VALUES(1) UNION ALL SELECT x+1"
                   " FROM s WHERE x<8192) INSERT INTO t SELECT x,"
                   " (x*971)%16381 FROM s;",
                   NULL, NULL, NULL) != SQLITE_OK ||
      sqlite3_prepare_v2(db,
                         "SELECT v%37 AS g,COUNT(*),SUM(k) FROM t WHERE v>=?"
                         " GROUP BY g ORDER BY g",
                         -1, &q, NULL) != SQLITE_OK)
    return 1;
  unsigned hash = 43;
  for (int i = 0; i < 8; ++i) {
    if (sqlite3_bind_int(q, 1, 947 * i) != SQLITE_OK)
      return 2;
    int rc;
    while ((rc = sqlite3_step(q)) == SQLITE_ROW)
      for (int j = 0; j < 3; ++j)
        hash = hash * 33 + (unsigned)sqlite3_column_int(q, j);
    if (rc != SQLITE_DONE || sqlite3_reset(q) != SQLITE_OK)
      return 3;
  }
  sqlite3_finalize(q);
  sqlite3_close(db);
  printf("%08x\n", hash);
  return 0;
}
