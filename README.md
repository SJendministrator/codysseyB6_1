# codysseyB6_1 · 엘소드 레이드 기록 데이터베이스

플레이어가 캐릭터를 만들고, 캐릭터가 레이드 던전에 도전한 기록을 저장하는 SQL 실습 데이터베이스입니다.
백엔드 프레임워크 없이 **테이블 설계 → 데이터 입력 → 요구사항을 SQL 쿼리로 해결**하는 흐름을 정리했습니다.

## 요구사항 확인표

| 요구사항 | 결과 | 위치 |
|---|---|---|
| 테이블 4개 이상 | 5개 | `schema.sql` |
| 1:N 관계 2개 이상 | 4개 | `schema.sql`, [ERD](#3-erd) |
| PK / FK / NOT NULL / UNIQUE | 모두 적용 + CHECK | `schema.sql` |
| FK 실제 동작 (없는 값 참조 차단) | `PRAGMA foreign_keys = ON` | `results/B03.md` |
| 테이블당 10행 이상 | 11 / 16 / 11 / 16 / 30행 | `data.sql` |
| 부모 테이블 먼저 입력 | player·job_class·dungeon → game_character → clear_record | `data.sql` |
| 쿼리 15개 이상 | 18개 | `queries.sql` |
| 기본 조회 4 / 조인 4 / 집계 3 / 서브쿼리 1 / 수정·삭제 2 / 인덱스 1 | 5 / 4 / 4 / 2 / 3 / 1 | [쿼리 목록](#6-쿼리-목록) |
| 쿼리마다 한 줄 설명 | `-- [Qnn] 설명` | `queries.sql` |
| 실행 결과 폴더 | 쿼리별 `.md` 파일 | `results/` |
| (선택) ERD | `erd.png` | [ERD](#3-erd) |
| 보너스 3개 | JOIN vs 서브쿼리, FK 에러, 지표 3개 | `bonus.sql`, `results/bonus_results.md` |

---

## 1. 실행 환경

| 항목 | 내용 |
|---|---|
| DB | **SQLite 3.43** (macOS 기본 설치, 서버 불필요) |
| 도구 | `sqlite3` CLI, VS Code **SQLite Viewer** 확장 (데이터 확인용) |
| 선택 이유 | 설치·서버 실행 없이 파일 하나로 동작해서 공용 PC에서도 바로 재현 가능 |

DB 전용 문법은 쿼리 옆에 `[SQLite 전용]` 주석으로 표시했습니다.

| SQLite 전용 문법 | 쓰인 곳 | 표준/다른 DB에서는 |
|---|---|---|
| `PRAGMA foreign_keys = ON` | 모든 SQL 파일 맨 위 | MySQL·PostgreSQL은 FK 검사가 기본으로 켜져 있음 |
| `strftime('%Y-%m', 날짜)` | Q12, B06 | MySQL `DATE_FORMAT`, PostgreSQL `TO_CHAR` |
| `EXPLAIN QUERY PLAN` | Q18 | MySQL·PostgreSQL은 `EXPLAIN` |

## 2. 폴더 구조와 실행 방법

```
codysseyB6_1/
├── schema.sql        # [제출 1] 스키마 생성 (CREATE TABLE)
├── data.sql          # [제출 2] 샘플 데이터 (INSERT)
├── queries.sql       # [제출 3] 핵심 쿼리 18개
├── results/          # [제출 4] 실행 결과 (Q01~Q18.md, all_results.md)
├── erd.png           # [선택] ERD 이미지
├── bonus.sql         # 보너스 과제
├── run_queries.sh    # 초기화 + 전체 실행 + 결과 저장 스크립트
└── README.md
```

**한 번에 실행 (결과 파일까지 새로 만들기)**
```bash
bash run_queries.sh
```
1. `elsword.db`를 지우고 `schema.sql` → `data.sql` 순서로 다시 만듭니다.
2. `queries.sql`을 `-- [Qnn]` 줄 기준으로 나눠 하나씩 실행하고 `results/Qnn.md`로 저장합니다.
3. DB를 다시 초기화한 뒤 `bonus.sql`을 같은 방식으로 실행합니다. (FK 에러 메시지도 결과에 남김)

**직접 실행**
```bash
sqlite3 elsword.db < schema.sql
sqlite3 elsword.db < data.sql
sqlite3 elsword.db          # 접속 후
sqlite> PRAGMA foreign_keys = ON;
sqlite> .mode table
sqlite> SELECT * FROM job_class;
```

> **주의 1.** `queries.sql`의 Q15~Q17은 데이터를 바꿉니다. 처음 상태로 돌리려면 `schema.sql` → `data.sql`을 다시 실행하거나 `run_queries.sh`를 실행하세요.
>
> **주의 2.** 맥 기본 `sqlite3`는 한글을 1칸으로 계산해서 터미널 표가 조금 삐뚤어집니다. 데이터 문제는 아니며, `results/`의 `.md` 파일은 GitHub나 VS Code 미리보기(`Cmd+Shift+V`)에서 반듯하게 보입니다.
>
> **주의 3.** `elsword.db`는 SQL 파일로 언제든 다시 만들 수 있어서 `.gitignore`로 제외했습니다.

## 3. ERD

![ERD](erd.png)

```
player    ──1:N──┐
                 ├──▶ game_character ──1:N──┐
job_class ──1:N──┘                          ├──▶ clear_record
dungeon   ──────────────────────1:N─────────┘
```

## 4. 테이블 설계

| 테이블 | 의미 | 행 수 | 설명 |
|---|---|---|---|
| `player` | 플레이어 계정 | 11 | 닉네임·이메일 중복 불가, 상태 `ACTIVE`/`BANNED` |
| `job_class` | 전직 | 16 | 캐릭터마다 1개 라인만 사용, 포지션 `딜러`/`지원` |
| `dungeon` | 던전 | 11 | 레이드 묶음(`raid_group`)과 통칭(`nickname`, 레이드에만 있음) |
| `game_character` | 플레이어가 만든 캐릭터 | 16 | 레벨 1~99, 어떤 플레이어의 어떤 전직인지 FK로 연결 |
| `clear_record` | 던전 도전 기록 | 30 | 결과 `CLEAR`/`FAIL`, 실패하면 클리어 시간 `NULL` |

### 관계 (1:N 4개)

| 부모 (1) | 자식 (N) | FK | 의미 |
|---|---|---|---|
| player | game_character | `player_id` | 플레이어 1명이 캐릭터 여러 개를 가짐 |
| job_class | game_character | `job_id` | 전직 1개를 여러 캐릭터가 선택 |
| game_character | clear_record | `character_id` | 캐릭터 1개가 여러 번 도전 |
| dungeon | clear_record | `dungeon_id` | 던전 1개에 여러 도전 기록 |

`clear_record`는 **캐릭터와 던전의 N:M 관계**(한 캐릭터가 여러 던전, 한 던전에 여러 캐릭터)를 1:N 두 개로 풀어낸 연결 테이블입니다. 도전 일시·결과·시간처럼 "관계 자체가 가진 정보"를 이 테이블에 저장합니다.

### 제약조건

| 제약 | 적용 컬럼 | 목적 |
|---|---|---|
| `PRIMARY KEY` | 모든 테이블의 `id` | 행을 하나로 특정 |
| `FOREIGN KEY` | 위 관계 4개 | 없는 플레이어·캐릭터·던전 참조 차단 |
| `NOT NULL` | 닉네임, 이메일, 캐릭터 이름, 레벨, 도전 일시 등 | 필수값 누락 방지 |
| `UNIQUE` | 닉네임, 이메일, 전직 이름, 기본 캐릭터, 던전 이름, 캐릭터 이름 | 중복 방지 |
| `CHECK` | 레벨 1~99, 라인 1~4, 결과·상태·포지션 값 | 잘못된 값 입력 방지 |
| `DEFAULT` | `player.status = 'ACTIVE'` | 가입 시 기본 상태 |

### 컬럼 타입 선택
- 이름·상태 같은 글자: `VARCHAR(n)`
- id·레벨·초 단위 시간: `INTEGER` (평균·합계 계산이 되도록 숫자로 저장)
- 날짜: `DATE`(`YYYY-MM-DD`), 일시: `DATETIME`(`YYYY-MM-DD HH:MM:SS`)
  - SQLite는 날짜를 문자열로 저장하지만, 이 형식을 지키면 문자열 비교(`<`)와 정렬이 날짜 순서와 같아집니다.

## 5. 샘플 데이터

- **실제 데이터:** 전직 16개와 던전 11개는 엘소드 실제 이름입니다. (전직은 캐릭터마다 1개 라인만 선택)
- **가상 데이터:** 플레이어·캐릭터·도전 기록은 연습용으로 만든 값입니다. 이메일은 모두 `example.com`입니다.
- **일부러 비워 둔 데이터:** LEFT JOIN과 서브쿼리 결과가 의미 있게 나오도록 아래 데이터를 넣었습니다.

| 데이터 | 확인하는 쿼리 |
|---|---|
| 캐릭터가 없는 플레이어 `접속만함` | Q08 (LEFT JOIN), Q15 (서브쿼리) |
| 아무도 키우지 않는 전직 `엑시투스` | Q10에서 INNER JOIN이라 빠짐 |
| 도전 기록이 없는 캐릭터 `혜성포격`, `장미총잡이` | Q09 (LEFT JOIN + IS NULL) |
| 도전 기록이 없는 던전 `오케스트라 홀` | Q11 (도전 0회로 표시) |

## 6. 쿼리 목록

각 쿼리의 SQL과 결과는 `results/Qnn.md`, 전체는 `results/all_results.md`에 있습니다.

| 번호 | 범주 | 확인하는 것 | 핵심 문법 |
|---|---|---|---|
| Q01 | 기본 조회 | 레벨 95 이상 캐릭터를 레벨 높은 순으로 | WHERE, ORDER BY |
| Q02 | 기본 조회 | 최근 가입 플레이어 5명 | ORDER BY, LIMIT |
| Q03 | 기본 조회 | 지원 포지션 전직만 | WHERE |
| Q04 | 기본 조회 | 통칭이 있는 레이드 던전만 | IS NOT NULL |
| Q05 | 기본 조회 | 이름에 '의'가 들어간 캐릭터 검색 | LIKE |
| Q06 | 조인 | 캐릭터 + 주인 닉네임 + 전직 이름 | INNER JOIN ×2 |
| Q07 | 조인 | 레이드 클리어 기록 상세 | INNER JOIN ×2 + WHERE |
| Q08 | 조인 | 캐릭터 없는 플레이어까지 포함한 목록 | LEFT JOIN |
| Q09 | 조인 | 한 번도 도전하지 않은 캐릭터 | LEFT JOIN + IS NULL |
| Q10 | 집계 | 포지션별 캐릭터 수와 평균 레벨 | COUNT, AVG, GROUP BY |
| Q11 | 집계 | 던전별 도전 수·클리어율·평균 시간 | COUNT, SUM, AVG, LEFT JOIN |
| Q12 | 집계 | 월별 도전·클리어 추이 | GROUP BY, strftime |
| Q13 | 집계 | 클리어 3회 이상 플레이어 랭킹 | GROUP BY, HAVING |
| Q14 | 서브쿼리 | 평균 레벨보다 높은 캐릭터 | WHERE 절 서브쿼리 |
| Q15 | 서브쿼리 + 수정 | 캐릭터 없는 플레이어를 BANNED 처리 | NOT IN 서브쿼리, UPDATE |
| Q16 | 수정 | 캐릭터 레벨 수정 후 확인 | UPDATE |
| Q17 | 삭제 | 11월 이전 실패 기록 정리 (30 → 28건) | DELETE |
| Q18 | 인덱스 | `clear_record(dungeon_id)` 인덱스 생성과 사용 확인 | CREATE INDEX, EXPLAIN QUERY PLAN |

**Q18 인덱스 적용 이유:** 던전별 기록·랭킹(Q07, Q11, B07, B08)은 `dungeon_id`로 기록을 찾는데, 인덱스가 없으면 기록 전체를 처음부터 끝까지 훑어야 합니다. 실행 계획에 `SEARCH clear_record USING INDEX idx_clear_record_dungeon`이 나와 인덱스가 실제로 쓰이는 것을 확인했습니다.

**UPDATE/DELETE 안전 장치:** 모든 수정·삭제에 `WHERE`를 붙였고, 실행 전후 결과를 함께 조회해 몇 건이 바뀌었는지 확인합니다.

## 7. 보너스 과제

`bonus.sql` / 결과 `results/bonus_results.md`

### ① 같은 요구를 JOIN과 서브쿼리로 풀기 (B01, B02)
요구: **"레이드 던전을 한 번이라도 클리어한 캐릭터"**

| | JOIN (B01) | 서브쿼리 (B02) |
|---|---|---|
| 방식 | 세 테이블을 이어 붙인 뒤 조건으로 거름 | 조건에 맞는 캐릭터 id 목록을 먼저 구하고 `IN`으로 거름 |
| 결과 | 10행 (캐릭터 × 레이드 조합) | 5행 (캐릭터만) |
| 중복 | 한 캐릭터가 여러 번 클리어하면 중복 → `DISTINCT` 필요 | `IN`은 "있냐 없냐"만 보므로 중복 없음 |
| 장점 | 어떤 레이드를 깼는지 등 **다른 테이블 컬럼을 같이 보여줄 수 있음** | "조건을 만족하는 대상 찾기"라는 **의도가 읽기 쉬움** |

결론: 다른 테이블의 정보도 함께 보여줘야 하면 JOIN, 존재 여부로 걸러내기만 하면 서브쿼리가 자연스럽습니다.

### ② 데이터 정합성 깨뜨려 보기 (B03 ~ B05)

| 시도 | 결과 | 막힌 이유 |
|---|---|---|
| B03. 없는 캐릭터(999)의 도전 기록 입력 | `FOREIGN KEY constraint failed`, 저장된 행 0건 | `character_id`가 가리킬 부모 행이 `game_character`에 없음 |
| B04. 캐릭터가 있는 플레이어(엘붕이) 삭제 | `FOREIGN KEY constraint failed`, 플레이어 그대로 남음 | 자식(`game_character`)이 아직 이 플레이어를 참조 중이라 지우면 "주인 없는 캐릭터"가 생김 |

**고치는 방법 (B05):** 부모부터 순서대로 넣습니다. `player`(신규유저) → `game_character`(첫키림) → `clear_record` 순서로 입력하면 정상 저장됩니다. 삭제는 반대로 자식 기록을 먼저 지우거나, 설계 단계에서 `ON DELETE CASCADE`(부모 삭제 시 자식도 삭제)를 정할 수 있습니다. 이 DB는 도전 기록이 실수로 함께 지워지지 않도록 CASCADE를 쓰지 않았습니다.

> SQLite는 `PRAGMA foreign_keys = ON`을 켜지 않으면 B03도 그냥 저장됩니다. 그래서 모든 SQL 파일 맨 위에 이 설정을 넣었습니다.

### ③ 미니 리포트: 핵심 지표 3개 (B06 ~ B08)

| 지표 | 쿼리 | 알 수 있는 것 |
|---|---|---|
| 1. 월별 도전 수와 클리어율 | B06 | 유저 활동량이 늘고 있는지, 시기별 성공률 |
| 2. 레이드별 난이도 (클리어율·평균 시간) | B07 | 클리어율이 낮고 오래 걸릴수록 어려운 레이드 → 이 데이터에서는 란레가 가장 어려움 |
| 3. 레이드별 최단 클리어 기록 보유자 | B08 | 던전마다 `MIN`을 구하는 상관 서브쿼리로 랭킹 1위 추출 |

## 8. 개념 정리

**데이터베이스와 엑셀의 차이**
엑셀은 표 하나에 모든 정보를 적기 때문에, 플레이어 닉네임을 캐릭터마다·기록마다 반복해서 적게 됩니다. 닉네임이 바뀌면 모든 줄을 고쳐야 하고 하나라도 빠뜨리면 데이터가 어긋납니다. DB는 플레이어·캐릭터·기록을 테이블로 나누고 `id`로만 연결하므로, 닉네임은 `player`에 한 번만 저장됩니다. 또 FK·NOT NULL·UNIQUE 같은 **규칙을 DB가 직접 지켜 주기** 때문에 잘못된 데이터가 들어오지 않습니다.

**PK와 FK**
- PK(기본키): 테이블 안에서 행 하나를 특정하는 값. 중복과 NULL이 불가능합니다. (`player.id`)
- FK(외래키): 다른 테이블의 PK를 가리키는 값. 가리키는 행이 실제로 있어야만 저장됩니다. (`game_character.player_id → player.id`)
- 1:N: 부모 1행에 자식 여러 행이 연결되는 관계. FK는 항상 **N쪽(자식)**에 둡니다.

**SELECT / INSERT / UPDATE / DELETE**
| 문 | 언제 | 예 |
|---|---|---|
| SELECT | 조회 | 레벨 95 이상 캐릭터 보기 (Q01) |
| INSERT | 새 데이터 추가 | 신규 플레이어 가입 (B05) |
| UPDATE | 기존 데이터 변경 | 레벨업, 계정 정지 (Q15, Q16) |
| DELETE | 데이터 삭제 | 오래된 실패 기록 정리 (Q17) |

**JOIN과 GROUP BY**
- JOIN: 나눠 저장한 테이블을 FK로 다시 이어 붙여 한 번에 조회합니다. `INNER JOIN`은 양쪽에 짝이 있는 행만, `LEFT JOIN`은 왼쪽 테이블의 행을 모두 남기고 짝이 없으면 `NULL`로 채웁니다. (Q06 vs Q08)
- GROUP BY: 같은 값끼리 묶어서 `COUNT`, `SUM`, `AVG`로 요약합니다. 묶은 뒤의 조건은 `WHERE`가 아니라 `HAVING`으로 겁니다. (Q13)

**검색·정렬·집계·랭킹**
검색은 `WHERE`·`LIKE`(Q05), 정렬은 `ORDER BY`(Q01), 집계는 `GROUP BY` + 집계 함수(Q10~Q12), 랭킹은 집계 결과를 `ORDER BY ... DESC` + `LIMIT`(Q02, Q13)으로 풉니다.

**인덱스**
책 뒤의 색인처럼, 특정 컬럼 값으로 행을 빠르게 찾게 해 주는 별도 자료구조입니다. `WHERE`·`JOIN`·`ORDER BY`에 자주 쓰이는 컬럼(특히 FK)에 걸면 좋습니다. 대신 INSERT·UPDATE 때 인덱스도 함께 고쳐야 해서 쓰기가 조금 느려지므로, 값이 자주 바뀌거나 조회에 거의 안 쓰는 컬럼에는 걸지 않습니다.
