-- ============================================================
-- Migration: add_three_tenths_special_rule
-- Description: 3割特例 (令和8年度税制改正): individuals, tax years 2027-2028
-- ============================================================

ALTER TABLE public.app_settings
  ADD COLUMN IF NOT EXISTS use_three_tenths_special_rule BOOLEAN NOT NULL DEFAULT FALSE;
