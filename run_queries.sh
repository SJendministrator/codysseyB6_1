#!/bin/bash
# ============================================================
# run_queries.sh : DB 초기화 → queries.sql / bonus.sql 실행 → results/ 에 결과 저장
# 실행 : bash run_queries.sh
# 결과 : results/Q01.md ~ Q18.md, results/all_results.md
#        results/B01.md ~ B08.md, results/bonus_results.md
# ============================================================
set -e
cd "$(dirname "$0")"                       # 스크립트가 있는 폴더(레포 루트)에서 실행

DB=elsword.db
OUT=results


# ------------------------------------------------------------
# [1] DB 를 처음 상태로 다시 만드는 함수 (UPDATE/DELETE 결과가 남지 않도록)
# ------------------------------------------------------------
reset_db() {
  rm -f "$DB"
  sqlite3 "$DB" < schema.sql
  sqlite3 "$DB" < data.sql
  echo "DB 초기화 완료: $DB"
}


# ------------------------------------------------------------
# [2] SQL 파일 하나를 "-- [Q01]" / "-- [B01]" 줄 기준으로 쪼개서 실행하는 함수
#     $1 = SQL 파일,  $2 = 모아 쓸 결과 파일,  $3 = 결과 파일 제목
# ------------------------------------------------------------
run_file() {
  local sql_file=$1 all=$2 heading=$3
  local tmp
  tmp=$(mktemp -d)

  # 2-1. 쪼개기: 제목 줄을 만나면 새 파일(Q01.sql 등)에 쓰기 시작
  awk -v dir="$tmp" '
    /^-- \[[QB][0-9][0-9]\]/      { file = dir "/" substr($0, 5, 3) ".sql" }   # "-- [Q01]" → Q01.sql
    /^-- ====/ || /^-- \[[0-9]\]/ { next }                                     # 구역 구분선·구역 제목은 건너뜀
    file != ""                    { print > file }
  ' "$sql_file"

  echo "# $heading (SQLite $(sqlite3 --version | cut -d' ' -f1))" > "$all"

  # 2-2. 조각마다 실행해서 results/Xnn.md 로 저장
  for f in "$tmp"/*.sql; do
    local id title md
    id=$(basename "$f" .sql)
    title=$(head -n 1 "$f" | sed 's/^-- //')
    md="$OUT/$id.md"
    {
      echo "## $title"
      echo
      echo '```sql'
      tail -n +2 "$f" | awk '{ l[NR] = $0; if ($0 != "") last = NR } END { for (i = 1; i <= last; i++) print l[i] }'   # 제목 줄 빼고, 끝의 빈 줄 제거
      echo '```'
      echo
      echo '**결과**'
      echo
      # 에러 메시지(2>&1)도 결과에 남김 → FK 에러 확인용
      # 결과 표가 여러 개면(예: 수정 전/후) 표 사이에 빈 줄을 넣어 따로 보이게 함
      { echo "PRAGMA foreign_keys = ON;"; cat "$f"; } | sqlite3 -markdown "$DB" 2>&1 \
        | awk '{ line[NR] = $0 }
               END { for (i = 1; i <= NR; i++) {
                       if (i > 1 && line[i] ~ /^\|/ && line[i-1] ~ /^\|/ && line[i+1] ~ /^\|-/) print ""
                       if (line[i] ~ /error/) { print "> ⛔ " line[i]; print "" } else print line[i] } }' \
        || true
      echo
    } > "$md"
    cat "$md" >> "$all"
    echo "저장: $md"
  done
  rm -rf "$tmp"
}


# ------------------------------------------------------------
# [3] 실행: 필수 쿼리 → (DB 다시 초기화) → 보너스
# ------------------------------------------------------------
rm -rf "$OUT" && mkdir -p "$OUT"

reset_db
run_file queries.sql "$OUT/all_results.md"   "핵심 쿼리 실행 결과"

reset_db
run_file bonus.sql   "$OUT/bonus_results.md" "보너스 과제 실행 결과"

echo "완료: $OUT/ 폴더 확인"
