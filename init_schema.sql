-- [WildCard] Database Schema for Supabase
-- Based on the 'Loss Analysis & Education Agent' workflow
-- 2026-01-09

-- 1. Enable necessary extensions (if needed later)
-- create extension if not exists vector; 

-- [Step 1] 손실 사건 입력 (N1: Loss Input)
-- 사용자가 처음에 입력하는 Raw Data
create table if not exists loss_cases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users not null,

  -- 입력 데이터
  stock_symbol text not null,       -- 종목명 (예: NVDA)
  buy_date date,                    -- 매수일
  sell_date date,                   -- 매도일
  buy_price numeric,                -- 매수가
  sell_price numeric,               -- 매도가

  -- 사용자의 초기 진술
  user_reason text,                 -- "왜 샀나요?" (예: 유튜브 보고, 호재인 줄 알았다)

  created_at timestamptz default now()
);

-- [Step 2] 전문 에이전트 분석 결과 (N6, N7, N8)
-- N5(Router)가 작업을 분배하면 각 에이전트가 데이터를 채워 넣는 곳

-- A. N6: 주가 분석 (Stock Analyst)
create table if not exists analysis_technical (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references loss_cases not null,

  -- 기술적 지표 스냅샷 (매수/매도 시점)
  rsi_at_entry numeric,             -- 매수 시점 RSI
  macd_signal text,                 -- MACD 상태 (Golden Cross 등)
  trend_status text,                -- 추세 (Uptrend, Downtrend)

  -- 차트 데이터 (프론트엔드 렌더링용)
  chart_snapshot jsonb              
);

-- B. N7: 뉴스 및 시황 분석 (News Summarizer) - *사용자 담당 파트*
create table if not exists analysis_market_context (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references loss_cases not null,

  -- 1. 뉴스 검색 결과 (JSON Array)
  -- 예: [{"title": "...", "date": "...", "source": "...", "url": "..."}]
  key_headlines jsonb,              
  
  -- 2. 관련 키워드
  related_keywords text[],          -- 예: ['금리인상', '어닝쇼크']

  -- 3. 시황 분석
  market_sentiment_index int,       -- 공포/탐욕 지수 (0~100)
  market_condition_summary text,    -- 요약: "당시는 하락장 초입이었습니다."

  -- 4. 팩트 체크 (핵심 기능)
  -- 사용자의 user_reason과 실제 뉴스를 비교
  fact_check_result text            -- "호재라고 생각했지만 사실 악재 뉴스가 더 많았습니다."
);

-- C. N8: 개념 설명 (Concept Explainer)
create table if not exists analysis_concepts (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references loss_cases not null,

  detected_concepts text[],         -- 식별된 부족한 개념 (예: ['손절', '물타기'])
  explanation_content jsonb,        -- 개념 설명 카드 데이터
  learning_material_link text       -- 추천 학습 자료 링크
);

-- [Step 3] 최종 리포트 생성 (N10: Report Generator)
-- 위 3가지 분석 결과를 종합하여 생성된 최종 결과물
create table if not exists loss_reports (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references loss_cases not null,

  -- 리포트 내용
  title text,                       -- 리포트 제목 (예: "뇌동매매로 인한 손실 분석")
  summary_3line text,               -- 3줄 요약
  final_diagnosis text,             -- 최종 진단 (손실 원인)

  -- 구조화된 리포트 본문 (프론트엔드 렌더링용)
  report_sections jsonb,            -- { "technical": ..., "news": ..., "advice": ... }

  -- 학습 추천
  recommended_actions text[],       -- "RSI 공부하기", "뉴스 크로스체크 습관" 등

  created_at timestamptz default now()
);

-- [Step 4] 채팅 루프 (Loop & N9 Fallback)
-- 리포트 생성 후 이어지는 대화
create table if not exists chat_interactions (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references loss_cases not null, -- 어떤 사건에 대한 대화인지

  role text check (role in ('user', 'assistant')),
  content text not null,

  -- 어떤 에이전트가 답변했는가? (N6~N9 중 누가 개입했는지 추적)
  responding_agent text,            -- 'StockAnalyst', 'NewsSummarizer', 'General'

  created_at timestamptz default now()
);
