# 보너스 과제 실행 결과 (SQLite 3.43.2)
## [B01] JOIN 방식: 세 테이블을 이어 붙인 뒤 조건으로 거르고, 중복은 DISTINCT 로 제거

```sql
SELECT DISTINCT c.name AS character_name, d.nickname AS raid
FROM game_character c
INNER JOIN clear_record r ON r.character_id = c.id
INNER JOIN dungeon      d ON r.dungeon_id   = d.id
WHERE r.result = 'CLEAR'
  AND d.nickname IS NOT NULL
ORDER BY c.name, raid;
```

**결과**

| character_name | raid |
|----------------|------|
| 나소드연구원         | 란레   |
| 나소드연구원         | 베르드  |
| 붉은기사단장         | 란레   |
| 붉은기사단장         | 로쏘레  |
| 빛의인도자          | 란레   |
| 빛의인도자          | 로쏘레  |
| 새벽의노아          | 란레   |
| 새벽의노아          | 로쏘레  |
| 새벽의노아          | 베르드  |
| 홍염의검           | 베르드  |

## [B02] 서브쿼리 방식: 조건에 맞는 캐릭터 id 목록을 먼저 구하고 IN 으로 거름

```sql
SELECT name AS character_name
FROM game_character
WHERE id IN (
    SELECT character_id
    FROM clear_record
    WHERE result = 'CLEAR'
      AND dungeon_id IN (SELECT id FROM dungeon WHERE nickname IS NOT NULL)
)
ORDER BY name;
```

**결과**

| character_name |
|----------------|
| 나소드연구원         |
| 붉은기사단장         |
| 빛의인도자          |
| 새벽의노아          |
| 홍염의검           |

## [B03] 존재하지 않는 캐릭터(999)의 기록 입력 시도 → FK 에러로 막혀야 함

```sql
INSERT INTO clear_record (character_id, dungeon_id, result, clear_time_sec, played_at)
VALUES (999, 9, 'CLEAR', 1300, '2026-12-20 21:00:00');

SELECT COUNT(*) AS record_count_after_fail FROM clear_record WHERE character_id = 999;
```

**결과**

> ⛔ Runtime error near line 3: FOREIGN KEY constraint failed (19)

| record_count_after_fail |
|-------------------------|
| 0                       |

## [B04] 캐릭터가 있는 플레이어(1번 엘붕이) 삭제 시도 → 자식이 참조 중이라 FK 에러

```sql
DELETE FROM player WHERE id = 1;

SELECT nickname FROM player WHERE id = 1;
```

**결과**

> ⛔ Runtime error near line 3: FOREIGN KEY constraint failed (19)

| nickname |
|----------|
| 엘붕이      |

## [B05] 고치는 방법: 부모(player → game_character)를 먼저 넣고 그 id 로 자식 기록 입력

```sql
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


--     (B05 에서 넣은 신규 데이터 1건이 포함된 상태)
```

**결과**

| nickname | character_name | dungeon | result |
|----------|----------------|---------|--------|
| 신규유저     | 첫키림            | 오케스트라 홀 | CLEAR  |

## [B06] 지표 1. 월별 도전 수와 클리어율 추이 (활동량이 늘고 있는지) [SQLite 전용: strftime]

```sql
SELECT strftime('%Y-%m', played_at)                                   AS month,
       COUNT(*)                                                       AS tries,
       SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END)              AS clears,
       ROUND(100.0 * SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END) / COUNT(*), 1) AS clear_rate_pct
FROM clear_record
GROUP BY month
ORDER BY month;
```

**결과**

|  month  | tries | clears | clear_rate_pct |
|---------|-------|--------|----------------|
| 2026-10 | 12    | 10     | 83.3           |
| 2026-11 | 11    | 8      | 72.7           |
| 2026-12 | 8     | 7      | 87.5           |

## [B07] 지표 2. 레이드별 난이도 (클리어율이 낮고 오래 걸릴수록 어려운 레이드)

```sql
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
```

**결과**

| raid | tries | clear_rate_pct | avg_clear_min |
|------|-------|----------------|---------------|
| 란레   | 6     | 66.7           | 23.5          |
| 로쏘레  | 4     | 75.0           | 17.4          |
| 베르드  | 4     | 75.0           | 20.6          |
| 서펜레  | 1     | 100.0          | 25.0          |

## [B08] 지표 3. 레이드별 최단 클리어 기록 보유자 (상관 서브쿼리로 던전마다 MIN 비교)

```sql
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
```

**결과**

| raid | character_name | job_name | best_sec |
|------|----------------|----------|----------|
| 로쏘레  | 새벽의노아          | 리버레이터    | 982      |
| 베르드  | 새벽의노아          | 리버레이터    | 1187     |
| 란레   | 나소드연구원         | 둠브링어     | 1376     |
| 서펜레  | 첫키림            | 엑시투스     | 1500     |

