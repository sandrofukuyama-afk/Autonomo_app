-- ============================================================
-- Migration: add_business_use
-- Description: Home/car business-use defaults, vehicles for depreciation and
--              deductible totals in closed months
-- ============================================================

ALTER TABLE public.app_settings
  ADD COLUMN IF NOT EXISTS business_use jsonb NOT NULL DEFAULT '{}'::jsonb;

-- Nulo nos meses fechados antes desta mudança: neles vale total_expenses.
ALTER TABLE public.monthly_fiscal_snapshots
  ADD COLUMN IF NOT EXISTS deductible_expenses numeric;

CREATE TABLE IF NOT EXISTS public.business_vehicles (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id             uuid NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  name                   text NOT NULL CHECK (length(trim(name)) > 0),
  kind                   text NOT NULL
    CHECK (kind IN ('car', 'kei', 'truck', 'dump_truck', 'motorcycle')),
  cost                   integer NOT NULL CHECK (cost > 0),
  tax_amount             integer CHECK (tax_amount >= 0 AND tax_amount < cost),
  tax_rate               numeric(5, 2),
  qualified_invoice_flag boolean NOT NULL DEFAULT false,
  first_registered_on    date,
  acquired_on            date NOT NULL CHECK (acquired_on >= DATE '2007-04-01'),
  private_before         boolean NOT NULL DEFAULT false,
  business_start_on      date NOT NULL,
  disposed_on            date,
  percent_by_year        jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now(),
  CHECK (first_registered_on IS NULL OR first_registered_on <= acquired_on),
  CHECK (business_start_on >= acquired_on),
  CHECK (disposed_on IS NULL OR disposed_on >= business_start_on)
);

CREATE INDEX IF NOT EXISTS idx_business_vehicles_company_id
  ON public.business_vehicles (company_id);

ALTER TABLE public.business_vehicles ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.business_vehicles FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.business_vehicles TO authenticated;
GRANT ALL ON public.business_vehicles TO service_role;

DROP POLICY IF EXISTS "business_vehicles_own" ON public.business_vehicles;
CREATE POLICY "business_vehicles_own"
  ON public.business_vehicles
  FOR ALL TO authenticated
  USING (company_id IN (
    SELECT c.id FROM public.companies c WHERE c.user_id = (SELECT auth.uid())
  ))
  WITH CHECK (company_id IN (
    SELECT c.id FROM public.companies c WHERE c.user_id = (SELECT auth.uid())
  ));
