-- ============================================================
-- 005_triggers.sql
-- Triggers
-- ============================================================

-- updated_at automático
CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.fn_update_updated_at();

CREATE TRIGGER trg_elderly_updated_at
  BEFORE UPDATE ON public.elderly
  FOR EACH ROW EXECUTE FUNCTION public.fn_update_updated_at();

CREATE TRIGGER trg_medications_updated_at
  BEFORE UPDATE ON public.medications
  FOR EACH ROW EXECUTE FUNCTION public.fn_update_updated_at();

CREATE TRIGGER trg_water_logs_updated_at
  BEFORE UPDATE ON public.water_logs
  FOR EACH ROW EXECUTE FUNCTION public.fn_update_updated_at();

-- Cria perfil ao registrar usuário via Supabase Auth
CREATE TRIGGER trg_on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.fn_handle_new_user();

-- Vincula criador ao idoso automaticamente
CREATE TRIGGER trg_on_elderly_created
  AFTER INSERT ON public.elderly
  FOR EACH ROW EXECUTE FUNCTION public.fn_link_elderly_creator();
