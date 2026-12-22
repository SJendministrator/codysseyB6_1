# 핵심 쿼리 실행 결과 (SQLite 3.43.2)
## [Q01] 레벨 95 이상 캐릭터를 레벨 높은 순으로 조회 (WHERE + ORDER BY)

```sql
SELECT name, level, created_at
FROM game_character
WHERE level >= 95
ORDER BY level DESC, created_at ASC;
```

**결과**

|  name  | level | created_at |
|--------|-------|------------|
| 붉은기사단장 | 99    | 2025-03-14 |
| 새벽의노아  | 99    | 2025-05-02 |
| 빛의인도자  | 99    | 2025-06-21 |
| 코드마스터  | 99    | 2025-09-30 |
| 나소드연구원 | 99    | 2026-02-17 |
| 보물사냥꾼  | 99    | 2026-06-08 |
| 비천일섬   | 98    | 2026-01-05 |
| 바람의궁수  | 97    | 2025-08-09 |
| 라비라비   | 95    | 2025-10-10 |

## [Q02] 가장 최근에 가입한 플레이어 5명 (ORDER BY + LIMIT)

```sql
SELECT nickname, joined_at
FROM player
ORDER BY joined_at DESC
LIMIT 5;
```

**결과**

| nickname | joined_at  |
|----------|------------|
| 접속만함     | 2026-11-30 |
| 엘리오스     | 2026-06-08 |
| 페이타악마    | 2026-04-23 |
| 알테라나소드   | 2026-02-17 |
| 벨더기사     | 2026-01-05 |

## [Q03] 지원 포지션 전직만 조회 (WHERE 문자열 조건)

```sql
SELECT base_character, name, line
FROM job_class
WHERE role = '지원';
```

**결과**

| base_character |  name   | line |
|----------------|---------|------|
| 아인             | 블루헨     | 2    |
| 라비             | 라디언트 소울 | 2    |

## [Q04] 통칭이 있는 던전 = 각 묶음의 레이드 던전만 조회 (IS NOT NULL)

```sql
SELECT raid_group, name, nickname
FROM dungeon
WHERE nickname IS NOT NULL
ORDER BY id;
```

**결과**

| raid_group |  name   | nickname |
|------------|---------|----------|
| 로쏘레        | 홍염의 요람  | 로쏘레      |
| 베르드        | 비원의 제단  | 베르드      |
| 란레         | 근원의 산실  | 란레       |
| 서펜레        | 오케스트라 홀 | 서펜레      |

## [Q05] 이름에 '의'가 들어간 캐릭터 검색 (LIKE 검색)

```sql
SELECT name, level
FROM game_character
WHERE name LIKE '%의%'
ORDER BY name;
```

**결과**

|  name  | level |
|--------|-------|
| 바람의궁수  | 97    |
| 복수의칼날  | 92    |
| 빛의인도자  | 99    |
| 새벽의노아  | 99    |
| 시간의마법사 | 90    |
| 홍염의검   | 94    |

## [Q06] 캐릭터마다 주인 닉네임과 전직 이름 함께 보기 (INNER JOIN 3테이블)

```sql
SELECT p.nickname, c.name AS character_name, j.base_character, j.name AS job_name, c.level
FROM game_character c
INNER JOIN player    p ON c.player_id = p.id
INNER JOIN job_class j ON c.job_id    = j.id
ORDER BY p.id, c.id;
```

**결과**

| nickname | character_name | base_character | job_name | level |
|----------|----------------|----------------|----------|-------|
| 엘붕이      | 붉은기사단장         | 엘소드            | 나이트엠퍼러   | 99    |
| 엘붕이      | 복수의칼날          | 레이븐            | 레이지하츠    | 92    |
| 노아사랑     | 새벽의노아          | 노아             | 리버레이터    | 99    |
| 노아사랑     | 라비라비           | 라비             | 라디언트 소울  | 95    |
| 힐러장인     | 빛의인도자          | 아인             | 블루헨      | 99    |
| 힐러장인     | 소울힐러           | 라비             | 라디언트 소울  | 88    |
| 루벤숲지킴이   | 바람의궁수          | 레나             | 데이브레이커   | 97    |
| 루벤숲지킴이   | 시간의마법사         | 아이샤            | 에테르세이지   | 90    |
| 하멜바다     | 코드마스터          | 이브             | 코드 에센시아  | 99    |
| 샌더모래     | 혜성포격           | 청              | 코멧 크루세이더 | 85    |
| 벨더기사     | 비천일섬           | 아라             | 비천       | 98    |
| 벨더기사     | 홍염의검           | 엘리시스           | 엠파이어 소드  | 94    |
| 알테라나소드   | 나소드연구원         | 애드             | 둠브링어     | 99    |
| 페이타악마    | 루시엘쌍둥이         | 루/시엘           | 이노센트     | 91    |
| 페이타악마    | 장미총잡이          | 로제             | 미네르바     | 76    |
| 엘리오스     | 보물사냥꾼          | 리티아            | 젬블리스     | 99    |

## [Q07] 레이드 던전(통칭 있음) 클리어 기록 상세 (INNER JOIN 3테이블 + 조건)

```sql
SELECT r.played_at, d.nickname AS raid, c.name AS character_name, r.clear_time_sec
FROM clear_record r
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN dungeon        d ON r.dungeon_id   = d.id
WHERE r.result = 'CLEAR'
  AND d.nickname IS NOT NULL
ORDER BY r.played_at;
```

**결과**

|      played_at      | raid | character_name | clear_time_sec |
|---------------------|------|----------------|----------------|
| 2026-10-04 22:00:00 | 로쏘레  | 붉은기사단장         | 1105           |
| 2026-10-05 20:15:00 | 로쏘레  | 새벽의노아          | 982            |
| 2026-10-05 20:15:00 | 로쏘레  | 빛의인도자          | 1043           |
| 2026-10-18 21:00:00 | 베르드  | 나소드연구원         | 1220           |
| 2026-10-18 21:00:00 | 베르드  | 새벽의노아          | 1187           |
| 2026-10-25 20:40:00 | 베르드  | 홍염의검           | 1302           |
| 2026-11-15 21:30:00 | 란레   | 새벽의노아          | 1398           |
| 2026-11-15 21:30:00 | 란레   | 빛의인도자          | 1421           |
| 2026-11-15 21:30:00 | 란레   | 나소드연구원         | 1376           |
| 2026-11-29 20:30:00 | 란레   | 붉은기사단장         | 1450           |

## [Q08] 모든 플레이어와 그 캐릭터 목록, 캐릭터가 없어도 플레이어는 표시 (LEFT JOIN)

```sql
SELECT p.nickname, c.name AS character_name, c.level
FROM player p
LEFT JOIN game_character c ON c.player_id = p.id
ORDER BY p.id, c.id;
```

**결과**

| nickname | character_name | level |
|----------|----------------|-------|
| 엘붕이      | 붉은기사단장         | 99    |
| 엘붕이      | 복수의칼날          | 92    |
| 노아사랑     | 새벽의노아          | 99    |
| 노아사랑     | 라비라비           | 95    |
| 힐러장인     | 빛의인도자          | 99    |
| 힐러장인     | 소울힐러           | 88    |
| 루벤숲지킴이   | 바람의궁수          | 97    |
| 루벤숲지킴이   | 시간의마법사         | 90    |
| 하멜바다     | 코드마스터          | 99    |
| 샌더모래     | 혜성포격           | 85    |
| 벨더기사     | 비천일섬           | 98    |
| 벨더기사     | 홍염의검           | 94    |
| 알테라나소드   | 나소드연구원         | 99    |
| 페이타악마    | 루시엘쌍둥이         | 91    |
| 페이타악마    | 장미총잡이          | 76    |
| 엘리오스     | 보물사냥꾼          | 99    |
| 접속만함     |                |       |

## [Q09] 한 번도 던전에 도전하지 않은 캐릭터 찾기 (LEFT JOIN + IS NULL)

```sql
SELECT c.name AS character_name, c.level
FROM game_character c
LEFT JOIN clear_record r ON r.character_id = c.id
WHERE r.id IS NULL;
```

**결과**

| character_name | level |
|----------------|-------|
| 혜성포격           | 85    |
| 장미총잡이          | 76    |

## [Q10] 포지션별 캐릭터 수와 평균 레벨 (COUNT, AVG, GROUP BY)

```sql
SELECT j.role,
       COUNT(c.id)            AS character_count,
       ROUND(AVG(c.level), 1) AS avg_level
FROM job_class j
INNER JOIN game_character c ON c.job_id = j.id
GROUP BY j.role;
```

**결과**

| role | character_count | avg_level |
|------|-----------------|-----------|
| 딜러   | 13              | 93.7      |
| 지원   | 3               | 94.0      |

## [Q11] 던전별 도전 수, 클리어 수, 클리어율, 평균 클리어 시간 (COUNT, SUM, AVG + LEFT JOIN)

```sql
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
```

**결과**

|     name      | tries | clears | clear_rate_pct | avg_clear_sec |
|---------------|-------|--------|----------------|---------------|
| 홍염이 울부짖는 탑    | 2     | 2      | 100.0          | 434.0         |
| 돌아올 수 없는 어둠   | 2     | 2      | 100.0          | 570.0         |
| 홍염의 요람        | 4     | 3      | 75.0           | 1043.0        |
| 야성에 잠식된 백귀의 성 | 2     | 2      | 100.0          | 679.0         |
| 비원의 제단        | 4     | 3      | 75.0           | 1236.0        |
| 매몰된 성전        | 2     | 2      | 100.0          | 569.0         |
| 피어난 광물지대      | 2     | 1      | 50.0           | 633.0         |
| 악몽의 보금자리      | 1     | 1      | 100.0          | 711.0         |
| 근원의 산실        | 6     | 4      | 66.7           | 1411.0        |
| 서펜티움 타워       | 5     | 4      | 80.0           | 817.0         |
| 오케스트라 홀       | 0     | 0      |                |               |

## [Q12] 월별 도전 건수와 클리어 건수 추이 (GROUP BY 날짜) [SQLite 전용: strftime]

```sql
SELECT strftime('%Y-%m', played_at)                        AS month,
       COUNT(*)                                            AS tries,
       SUM(CASE WHEN result = 'CLEAR' THEN 1 ELSE 0 END)   AS clears
FROM clear_record
GROUP BY month
ORDER BY month;
```

**결과**

|  month  | tries | clears |
|---------|-------|--------|
| 2026-10 | 12    | 10     |
| 2026-11 | 11    | 8      |
| 2026-12 | 7     | 6      |

## [Q13] 클리어 3회 이상 플레이어 랭킹 (COUNT + GROUP BY + HAVING + 정렬)

```sql
SELECT p.nickname, COUNT(*) AS clear_count
FROM clear_record r
INNER JOIN game_character c ON r.character_id = c.id
INNER JOIN player         p ON c.player_id    = p.id
WHERE r.result = 'CLEAR'
GROUP BY p.id, p.nickname
HAVING COUNT(*) >= 3
ORDER BY clear_count DESC, p.nickname;
```

**결과**

| nickname | clear_count |
|----------|-------------|
| 노아사랑     | 6           |
| 엘붕이      | 4           |
| 루벤숲지킴이   | 3           |
| 벨더기사     | 3           |
| 알테라나소드   | 3           |

## [Q14] 전체 평균 레벨보다 레벨이 높은 캐릭터 (WHERE 절 서브쿼리)

```sql
SELECT name, level,
       (SELECT ROUND(AVG(level), 1) FROM game_character) AS avg_level
FROM game_character
WHERE level > (SELECT AVG(level) FROM game_character)
ORDER BY level DESC;
```

**결과**

|  name  | level | avg_level |
|--------|-------|-----------|
| 붉은기사단장 | 99    | 93.8      |
| 새벽의노아  | 99    | 93.8      |
| 빛의인도자  | 99    | 93.8      |
| 코드마스터  | 99    | 93.8      |
| 나소드연구원 | 99    | 93.8      |
| 보물사냥꾼  | 99    | 93.8      |
| 비천일섬   | 98    | 93.8      |
| 바람의궁수  | 97    | 93.8      |
| 라비라비   | 95    | 93.8      |
| 홍염의검   | 94    | 93.8      |

## [Q15] 캐릭터가 하나도 없는 플레이어를 휴면 정지(BANNED) 처리 (서브쿼리 + UPDATE)

```sql
SELECT nickname, status FROM player
WHERE id NOT IN (SELECT player_id FROM game_character);

UPDATE player
SET status = 'BANNED'
WHERE id NOT IN (SELECT player_id FROM game_character);

SELECT nickname, status FROM player WHERE status = 'BANNED';
```

**결과**

| nickname | status |
|----------|--------|
| 접속만함     | ACTIVE |

| nickname | status |
|----------|--------|
| 접속만함     | BANNED |

## [Q16] 장미총잡이 레벨을 76 → 80 으로 수정 (UPDATE) 후 확인

```sql
UPDATE game_character
SET level = 80
WHERE name = '장미총잡이';

SELECT name, level FROM game_character WHERE name = '장미총잡이';
```

**결과**

| name  | level |
|-------|-------|
| 장미총잡이 | 80    |

## [Q17] 2026년 11월 이전 실패(FAIL) 기록 정리 (DELETE) 후 남은 기록 수 확인

```sql
SELECT COUNT(*) AS before_delete FROM clear_record;

DELETE FROM clear_record
WHERE result = 'FAIL'
  AND played_at < '2026-11-01';

SELECT COUNT(*) AS after_delete FROM clear_record;
```

**결과**

| before_delete |
|---------------|
| 30            |

| after_delete |
|--------------|
| 28           |

## [Q18] 던전별 기록 조회가 잦아서 clear_record.dungeon_id 에 인덱스 생성 (CREATE INDEX)

```sql
-- 적용 이유: 던전별 기록·랭킹(Q07, Q11)은 dungeon_id 로 찾는데, 인덱스가 없으면 기록 전체를 훑어야 한다.
DROP INDEX IF EXISTS idx_clear_record_dungeon;
CREATE INDEX idx_clear_record_dungeon ON clear_record(dungeon_id);

-- 인덱스가 실제로 쓰이는지 확인 [SQLite 전용: EXPLAIN QUERY PLAN]
EXPLAIN QUERY PLAN
SELECT * FROM clear_record WHERE dungeon_id = 9;
```

**결과**

QUERY PLAN
`--SEARCH clear_record USING INDEX idx_clear_record_dungeon (dungeon_id=?)

