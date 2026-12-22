#!/bin/bash
# ============================================================
# run_queries.sh : DB 초기화 → 쿼리 18개 실행 → results/ 에 결과 저장
# 실행 : chmod +x run_queries.sh && ./run_queries.sh
# ============================================================
set -e
cd "$(dirname "$0")"                       # 스크립트가 있는 폴더(레포 루트)에서 실행

DB=elsword.db
OUT=results

# ------------------------------------------------------------
# [1] DB 를 처음 상태로 다시 만들기 (UPDATE/DELETE 결과가 남지 않도록)
# ------------------------------------------------------------
rm -f "$DB"
sqlite3 "$DB" < schema.sql
sqlite3 "$DB" < data.sql
echo "DB 초기화 완료: $DB"

# ------------------------------------------------------------
# [2] queries.sql 을 "-- [Qnn]" 줄 기준으로 쪼개서 tmp 폴더에 저장
# ------------------------------------------------------------
rm -rf "$OUT" && mkdir -p "$OUT"
TMP=$(mktemp -d)
awk -v dir="$TMP" '
  /^-- \[Q[0-9][0-9]\]/ { file = dir "/" substr($0, 5, 3) ".sql" }   # "-- [Q01]" → Q01.sql
  /^-- ====/ || /^-- \[[0-9]\]/ { next }  # 구역 구분선·구역 제목은 건너뜀
  file != ""            { print > file }
' queries.sql

# ------------------------------------------------------------
# [3] 쿼리마다 실행해서 results/Qnn.md 와 results/all_results.md 에 저장
# ------------------------------------------------------------
ALL="$OUT/all_results.md"
echo "# 쿼리 실행 결과 (SQLite $(sqlite3 --version | cut -d' ' -f1))" > "$ALL"

for f in "$TMP"/Q*.sql; do
  id=$(basename "$f" .sql)
  title=$(head -n 1 "$f" | sed 's/^-- //')
  md="$OUT/$id.md"
  {
    echo "## $title"
    echo
    echo '```sql'
    tail -n +2 "$f" | sed '/^$/N;/^\n$/D'    # 제목 줄 제외한 SQL 본문
    echo '```'
    echo
    echo '**결과**'
    echo
    # 결과 표가 여러 개면(예: 수정 전/후) 표 사이에 빈 줄을 넣어 따로 보이게 함
    { echo "PRAGMA foreign_keys = ON;"; cat "$f"; } | sqlite3 -markdown "$DB" \
      | awk '{ line[NR] = $0 }
             END { for (i = 1; i <= NR; i++) {
                     if (i > 1 && line[i] ~ /^\|/ && line[i-1] ~ /^\|/ && line[i+1] ~ /^\|-/) print ""
                     print line[i] } }' \
      || echo "(실행 오류)"
    echo
  } > "$md"
  cat "$md" >> "$ALL"
  echo "저장: $md"
done

rm -rf "$TMP"
echo "완료: $OUT/ 폴더 확인"
