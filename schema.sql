-- ============================================================
-- schema.sql : 엘소드 레이드 기록 DB 스키마
-- DB      : SQLite 3.43
-- 실행    : sqlite3 elsword.db < schema.sql
-- 순서    : 부모 테이블(player, job_class, dungeon) → 자식 테이블
-- ============================================================


-- ------------------------------------------------------------
-- [0] 환경 설정
-- ------------------------------------------------------------
-- [SQLite 전용] FK 검사는 기본값이 꺼져 있다. 켜야 없는 값 참조가 막힌다.
--               접속할 때마다 다시 켜야 하므로 data.sql, queries.sql 맨 위에도 넣는다.
PRAGMA foreign_keys = ON;

-- 다시 실행해도 처음부터 만들어지도록 기존 테이블 삭제 (자식 → 부모 순서)
DROP TABLE IF EXISTS clear_record;
DROP TABLE IF EXISTS game_character;
DROP TABLE IF EXISTS dungeon;
DROP TABLE IF EXISTS job_class;
DROP TABLE IF EXISTS player;


-- ------------------------------------------------------------
-- [1] player : 플레이어 계정 (부모)
-- ------------------------------------------------------------
CREATE TABLE player (
    id          INTEGER PRIMARY KEY,                -- PK
    nickname    VARCHAR(30) NOT NULL UNIQUE,        -- 계정 닉네임 (중복 불가)
    email       VARCHAR(100) NOT NULL UNIQUE,       -- 로그인 이메일 (중복 불가)
    status      VARCHAR(10) NOT NULL DEFAULT 'ACTIVE'
                CHECK (status IN ('ACTIVE', 'BANNED')),  -- 계정 상태
    joined_at   DATE NOT NULL                       -- 가입일 (YYYY-MM-DD)
);


-- ------------------------------------------------------------
-- [2] job_class : 캐릭터별 전직 (부모)
--     캐릭터마다 1개 라인만 사용 → base_character 도 UNIQUE
-- ------------------------------------------------------------
CREATE TABLE job_class (
    id              INTEGER PRIMARY KEY,                   -- PK
    base_character  VARCHAR(20) NOT NULL UNIQUE,           -- 기본 캐릭터 (엘소드, 아이샤 ...)
    name            VARCHAR(30) NOT NULL UNIQUE,           -- 전직 이름 (나이트엠퍼러 ...)
    line            INTEGER NOT NULL CHECK (line BETWEEN 1 AND 4),  -- 전직 라인 1~4
    role            VARCHAR(10) NOT NULL
                    CHECK (role IN ('딜러', '지원'))       -- 포지션
);


-- ------------------------------------------------------------
-- [3] dungeon : 레이드 던전 (부모)
-- ------------------------------------------------------------
CREATE TABLE dungeon (
    id          INTEGER PRIMARY KEY,               -- PK
    name        VARCHAR(50) NOT NULL UNIQUE,       -- 던전 이름
    raid_group  VARCHAR(20) NOT NULL,              -- 레이드 묶음 (로쏘레, 베르드, 란레, 서펜레)
    nickname    VARCHAR(20)                        -- 통칭 (없으면 NULL)
);


-- ------------------------------------------------------------
-- [4] game_character : 플레이어가 만든 캐릭터 (자식)
--     player    1 : N game_character
--     job_class 1 : N game_character
-- ------------------------------------------------------------
CREATE TABLE game_character (
    id          INTEGER PRIMARY KEY,                           -- PK
    player_id   INTEGER NOT NULL,                              -- FK → player.id
    job_id      INTEGER NOT NULL,                              -- FK → job_class.id
    name        VARCHAR(30) NOT NULL UNIQUE,                   -- 캐릭터 이름 (서버 내 중복 불가)
    level       INTEGER NOT NULL CHECK (level BETWEEN 1 AND 99),  -- 레벨
    created_at  DATE NOT NULL,                                 -- 생성일

    FOREIGN KEY (player_id) REFERENCES player(id),
    FOREIGN KEY (job_id)    REFERENCES job_class(id)
);


-- ------------------------------------------------------------
-- [5] clear_record : 던전 도전 기록 (자식)
--     game_character 1 : N clear_record
--     dungeon        1 : N clear_record
--     → 캐릭터와 던전의 N:M 관계를 1:N 두 개로 풀어낸 테이블
-- ------------------------------------------------------------
CREATE TABLE clear_record (
    id              INTEGER PRIMARY KEY,                       -- PK
    character_id    INTEGER NOT NULL,                          -- FK → game_character.id
    dungeon_id      INTEGER NOT NULL,                          -- FK → dungeon.id
    result          VARCHAR(5) NOT NULL
                    CHECK (result IN ('CLEAR', 'FAIL')),       -- 결과
    clear_time_sec  INTEGER CHECK (clear_time_sec > 0),        -- 클리어 시간(초), 실패면 NULL
    played_at       DATETIME NOT NULL,                         -- 도전 일시 (YYYY-MM-DD HH:MM:SS)

    FOREIGN KEY (character_id) REFERENCES game_character(id),
    FOREIGN KEY (dungeon_id)   REFERENCES dungeon(id)
);
