-- Adds backend-controlled promotional offer display fields to app_config.
-- This is display-only: it never changes what the store actually charges
-- (that's fixed by the base plan price in Play Console / App Store Connect).
-- It just controls whether the app shows a crossed-out "original price"
-- next to the real price, as marketing framing.

alter table public.app_config
  add column if not exists is_offer_active boolean null default false,
  add column if not exists offer_monthly_original_price text null,
  add column if not exists offer_yearly_original_price text null,
  add column if not exists offer_badge_label text null default 'LIMITED OFFER';

-- Note: keep offer_badge_label percentage-free. The real discount ratio
-- isn't identical in every country's pricing (rounding differs per
-- currency), so a fixed "50% OFF" claim would be inaccurate in some
-- regions. The app now shows a "Limited Time Offer" banner plus a live,
-- store-fetched crossed-out original price instead of relying on this
-- label to convey the discount amount.

-- Example: turn the offer on, showing "$6.00" crossed out for monthly.
-- update public.app_config
--   set is_offer_active = true,
--       offer_monthly_original_price = '$6.00',
--       offer_yearly_original_price = '$48.00',
--       offer_badge_label = 'LIMITED OFFER'
--   where id = 1;

-- Example: turn the offer off (this is the only field that matters to
-- disable it — the price fields can stay populated for next time).
-- update public.app_config set is_offer_active = false where id = 1;
