-- ============================================================
-- Migration: add_blue_return_2027_requirements
-- Description: 青色申告特別控除 (令和9年分〜): e-Tax and quality electronic books
-- ============================================================

ALTER TABLE public.app_settings
  ADD COLUMN IF NOT EXISTS files_with_etax BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS keeps_quality_electronic_books BOOLEAN NOT NULL DEFAULT FALSE;
