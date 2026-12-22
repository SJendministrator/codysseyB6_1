-- ============================================================
-- bonus.sql : 보너스 과제 3개
-- 실행    : ./run_queries.sh  (results/bonus_results.md 에 저장됨)
-- 구성    : [1] 같은 요구를 JOIN / 서브쿼리 두 방식으로 풀기 (B01, B02)
--           [2] FK 정합성 일부러 깨뜨려 보기               (B03 ~ B05)
--           [3] 미니 리포트: 핵심 지표 3개                  (B06 ~ B08)
-- ============================================================

PRAGMA foreign_keys = ON;   -- [SQLite 전용] FK 검사 켜기


-- ============================================================
-- [1] JOIN vs 서브쿼리
--     요구: "레이드 던전(통칭 있는 던전)을 한 번이라도 클리어한 캐릭터"
-- ============================================================

-- [B01] JOIN 방식: 세 테이블을 이어 붙인 뒤 조건으로 거르고, 중복은 DISTINCT 로 제거
SELECT DISTINCT c.name AS character_name, d.nickname AS raid
FROM game_character c
INNER JOIN clear_record r ON r.character_id = c.id
INNER JOIN dungeon      d ON r.dungeon_id   = d.id
WHERE r.result = 'CLEAR'
  AND d.nickname IS NOT NULL
ORDER BY c.name, raid;

-- [B02] 서브쿼리 방식: 조건에 맞는 캐릭터 id 목록을 먼저 구하고 IN 으로 거름
SELECT name AS character_name
FROM game_character
WHERE id IN (
    SELECT character_id
    FROM clear_record
    WHERE result = 'CLEAR'
      AND dungeon_id IN (SELECT id FROM dungeon WHERE nickname IS NOT NULL)
)
ORDER BY name;


-- ============================================================
-- [2] 데이터 정합성 깨뜨려 보기 (FK 에러)
-- ============================================================

-- [B03] 존재하지 않는 캐릭터(999)의 기록 입력 시도 → FK 에러로 막혀야 함
INSERT INTO clear_record (character_id, dungeon_id, result, clear_time_sec, played_at)
VALUES (999, 9, 'CLEAR', 1300, '2026-12-20 21:00:00');

SELECT COUNT(*) AS record_count_after_fail FROM clear_record WHERE character_id = 999;

-- [B04] 캐릭터가 있는 플레이어(1번 엘붕이) 삭제 시도 → 자식이 참조 중이라 FK 에러
DELETE FROM player WHERE id = 1;

SELECT nickname FROM player WHERE id = 1;

-- [B05] 고치는 방법: 부모(player → game_character)를 먼저 넣고 그 id 로 자식 기록 입력
INSERT INTO player (id, nickname, email, joined_at)
VALUES (12, '신규유저', 'newbie@example.com', '2026-12-20');

INSERT INTO game_character (id, player_id, job_id, name, level, created_at)
VALUES (17, 12, 16, '첫키림', 99, '2026-12-20');

INSERT INTO clear_record (character_id, dungeon_id, result, clear_time_sec, played_at)
VALUES (17, 11, 'CLEAR', 1500, '2026-12-21 20:00:00');

SELECT p.nickname, c.name AS character_name, d.name AS dungeon, r.result
FROM clear_record r
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN player         p ON c.player_id    = p.id
INNER JOIN dungeon        d ON r.dungeon_id   = d.id
WHERE c.id = 17;


-- ============================================================
-- [3] 미니 리포트: 이 DB로 뽑을 수 있는 핵심 지표 3개
--     (B05 에서 넣은 신규 데이터 1건이 포함된 상태)
-- ============================================================

-- [B06] 지표 1. 월별 도전 수와 클리어율 추이 (활동량이 늘고 있는지) [SQLite 전용: strftime]
SELECT strftime('%Y-%m', played_at)                                   AS month,
       COUNT(*)                                                       AS tries,
       SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END)              AS clears,
       ROUND(100.0 * SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END) / COUNT(*), 1) AS clear_rate_pct
FROM clear_record
GROUP BY month
ORDER BY month;

-- [B07] 지표 2. 레이드별 난이도 (클리어율이 낮고 오래 걸릴수록 어려운 레이드)
SELECT d.nickname                                                     AS raid,
       COUNT(r.id)                                                    AS tries,
       ROUND(100.0 * SUM(CASE WHEN r.result = 'CLEAR' THEN 1 ELSE 0 END)
             / NULLIF(COUNT(r.id), 0), 1)                             AS clear_rate_pct,
       ROUND(AVG(r.clear_time_sec) / 60.0, 1)                         AS avg_clear_min
FROM dungeon d
LEFT JOIN clear_record r ON r.dungeon_id = d.id
WHERE d.nickname IS NOT NULL
GROUP BY d.id, d.nickname
ORDER BY clear_rate_pct ASC;

-- [B08] 지표 3. 레이드별 최단 클리어 기록 보유자 (상관 서브쿼리로 던전마다 MIN 비교)
SELECT d.nickname         AS raid,
       c.name             AS character_name,
       j.name             AS job_name,
       r.clear_time_sec   AS best_sec
FROM clear_record r
INNER JOIN dungeon        d ON r.dungeon_id   = d.id
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN job_class      j ON c.job_id       = j.id
WHERE d.nickname IS NOT NULL
  AND r.result = 'CLEAR'
  AND r.clear_time_sec = (
        SELECT MIN(r2.clear_time_sec)
        FROM clear_record r2
        WHERE r2.dungeon_id = r.dungeon_id
          AND r2.result = 'CLEAR'
  )
ORDER BY d.id;
