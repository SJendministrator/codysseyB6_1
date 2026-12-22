-- ============================================================
-- queries.sql : 핵심 쿼리 18개
-- 실행    : ./run_queries.sh  (결과가 results/ 폴더에 저장됨)
--           또는 sqlite3 elsword.db < queries.sql
-- 규칙    : 각 쿼리는 "-- [Qnn] 설명" 한 줄로 시작한다. (스크립트가 이 줄로 쿼리를 나눔)
-- 주의    : Q15~Q17 은 데이터를 바꾸므로 맨 뒤에 둔다.
--           처음 상태로 돌리려면 schema.sql → data.sql 을 다시 실행한다.
--
-- 범주별 개수
--   기본 조회 5 (Q01~Q05) / 조인 4 (Q06~Q09) / 집계 4 (Q10~Q13)
--   서브쿼리 2 (Q14, Q15 일부) / 수정·삭제 2 (Q16, Q17) / 인덱스 1 (Q18)
-- ============================================================

PRAGMA foreign_keys = ON;   -- [SQLite 전용] FK 검사 켜기


-- ============================================================
-- [1] 기본 조회 (WHERE, ORDER BY, LIMIT)
-- ============================================================

-- [Q01] 레벨 95 이상 캐릭터를 레벨 높은 순으로 조회 (WHERE + ORDER BY)
SELECT name, level, created_at
FROM game_character
WHERE level >= 95
ORDER BY level DESC, created_at ASC;

-- [Q02] 가장 최근에 가입한 플레이어 5명 (ORDER BY + LIMIT)
SELECT nickname, joined_at
FROM player
ORDER BY joined_at DESC
LIMIT 5;

-- [Q03] 지원 포지션 전직만 조회 (WHERE 문자열 조건)
SELECT base_character, name, line
FROM job_class
WHERE role = '지원';

-- [Q04] 통칭이 있는 던전 = 각 묶음의 레이드 던전만 조회 (IS NOT NULL)
SELECT raid_group, name, nickname
FROM dungeon
WHERE nickname IS NOT NULL
ORDER BY id;

-- [Q05] 이름에 '의'가 들어간 캐릭터 검색 (LIKE 검색)
SELECT name, level
FROM game_character
WHERE name LIKE '%의%'
ORDER BY name;


-- ============================================================
-- [2] 조인 (INNER JOIN 2개 이상, LEFT JOIN 1개 이상)
-- ============================================================

-- [Q06] 캐릭터마다 주인 닉네임과 전직 이름 함께 보기 (INNER JOIN 3테이블)
SELECT p.nickname, c.name AS character_name, j.base_character, j.name AS job_name, c.level
FROM game_character c
INNER JOIN player    p ON c.player_id = p.id
INNER JOIN job_class j ON c.job_id    = j.id
ORDER BY p.id, c.id;

-- [Q07] 레이드 던전(통칭 있음) 클리어 기록 상세 (INNER JOIN 3테이블 + 조건)
SELECT r.played_at, d.nickname AS raid, c.name AS character_name, r.clear_time_sec
FROM clear_record r
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN dungeon        d ON r.dungeon_id   = d.id
WHERE r.result = 'CLEAR'
  AND d.nickname IS NOT NULL
ORDER BY r.played_at;

-- [Q08] 모든 플레이어와 그 캐릭터 목록, 캐릭터가 없어도 플레이어는 표시 (LEFT JOIN)
SELECT p.nickname, c.name AS character_name, c.level
FROM player p
LEFT JOIN game_character c ON c.player_id = p.id
ORDER BY p.id, c.id;

-- [Q09] 한 번도 던전에 도전하지 않은 캐릭터 찾기 (LEFT JOIN + IS NULL)
SELECT c.name AS character_name, c.level
FROM game_character c
LEFT JOIN clear_record r ON r.character_id = c.id
WHERE r.id IS NULL;


-- ============================================================
-- [3] 집계 (COUNT, SUM, AVG + GROUP BY)
-- ============================================================

-- [Q10] 포지션별 캐릭터 수와 평균 레벨 (COUNT, AVG, GROUP BY)
SELECT j.role,
       COUNT(c.id)            AS character_count,
       ROUND(AVG(c.level), 1) AS avg_level
FROM job_class j
INNER JOIN game_character c ON c.job_id = j.id
GROUP BY j.role;

-- [Q11] 던전별 도전 수, 클리어 수, 클리어율, 평균 클리어 시간 (COUNT, SUM, AVG + LEFT JOIN)
SELECT d.name,
       COUNT(r.id)                                          AS tries,
       COALESCE(SUM(CASE WHEN r.result = 'CLEAR' THEN 1 ELSE 0 END), 0) AS clears,
       ROUND(100.0 * SUM(CASE WHEN r.result = 'CLEAR' THEN 1 ELSE 0 END)
             / NULLIF(COUNT(r.id), 0), 1)                   AS clear_rate_pct,
       ROUND(AVG(r.clear_time_sec), 0)                      AS avg_clear_sec
FROM dungeon d
LEFT JOIN clear_record r ON r.dungeon_id = d.id
GROUP BY d.id, d.name
ORDER BY d.id;

-- [Q12] 월별 도전 건수와 클리어 건수 추이 (GROUP BY 날짜) [SQLite 전용: strftime]
SELECT strftime('%Y-%m', played_at)                        AS month,
       COUNT(*)                                            AS tries,
       SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END)   AS clears
FROM clear_record
GROUP BY month
ORDER BY month;

-- [Q13] 클리어 3회 이상 플레이어 랭킹 (COUNT + GROUP BY + HAVING + 정렬)
SELECT p.nickname, COUNT(*) AS clear_count
FROM clear_record r
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN player         p ON c.player_id    = p.id
WHERE r.result = 'CLEAR'
GROUP BY p.id, p.nickname
HAVING COUNT(*) >= 3
ORDER BY clear_count DESC, p.nickname;


-- ============================================================
-- [4] 서브쿼리
-- ============================================================

-- [Q14] 전체 평균 레벨보다 레벨이 높은 캐릭터 (WHERE 절 서브쿼리)
SELECT name, level,
       (SELECT ROUND(AVG(level), 1) FROM game_character) AS avg_level
FROM game_character
WHERE level > (SELECT AVG(level) FROM game_character)
ORDER BY level DESC;

-- [Q15] 캐릭터가 하나도 없는 플레이어를 휴면 정지(BANNED) 처리 (서브쿼리 + UPDATE)
SELECT nickname, status FROM player
WHERE id NOT IN (SELECT player_id FROM game_character);

UPDATE player
SET status = 'BANNED'
WHERE id NOT IN (SELECT player_id FROM game_character);

SELECT nickname, status FROM player WHERE status = 'BANNED';


-- ============================================================
-- [5] 데이터 수정 및 삭제 (UPDATE, DELETE)
-- ============================================================

-- [Q16] 장미총잡이 레벨을 76 → 80 으로 수정 (UPDATE) 후 확인
UPDATE game_character
SET level = 80
WHERE name = '장미총잡이';

SELECT name, level FROM game_character WHERE name = '장미총잡이';

-- [Q17] 2026년 11월 이전 실패(FAIL) 기록 정리 (DELETE) 후 남은 기록 수 확인
SELECT COUNT(*) AS before_delete FROM clear_record;

DELETE FROM clear_record
WHERE result = 'FAIL'
  AND played_at < '2026-11-01';

SELECT COUNT(*) AS after_delete FROM clear_record;


-- ============================================================
-- [6] 인덱스
-- ============================================================

-- [Q18] 던전별 기록 조회가 잦아서 clear_record.dungeon_id 에 인덱스 생성 (CREATE INDEX)
-- 적용 이유: 던전별 기록·랭킹(Q07, Q11)은 dungeon_id 로 찾는데, 인덱스가 없으면 기록 전체를 훑어야 한다.
DROP INDEX IF EXISTS idx_clear_record_dungeon;
CREATE INDEX idx_clear_record_dungeon ON clear_record(dungeon_id);

-- 인덱스가 실제로 쓰이는지 확인 [SQLite 전용: EXPLAIN QUERY PLAN]
EXPLAIN QUERY PLAN
SELECT * FROM clear_record WHERE dungeon_id = 9;
