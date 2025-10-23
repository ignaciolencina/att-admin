-- Link public.profiles with auth.users FK
ALTER TABLE public.profiles 
  ADD CONSTRAINT fk_profiles_auth_users 
  FOREIGN KEY (profile_id) 
  REFERENCES auth.users(id) 
  ON DELETE CASCADE;

-- Trigger function insert after signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (
    profile_id,
    first_name,
    last_name,
    gender,
    dni,
    phone,
    birth_date,
    user_role
  )
  VALUES (
    NEW.id,
    NEW.raw_user_meta_data->>'first_name',
    NEW.raw_user_meta_data->>'last_name',
    (NEW.raw_user_meta_data->>'gender')::player_gender,
    NEW.raw_user_meta_data->>'dni',
    NEW.raw_user_meta_data->>'phone',
    (NEW.raw_user_meta_data->>'birth_date')::date,
    'player' -- Siempre player en registro
  );
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    RAISE EXCEPTION 'Error al crear perfil: %. Verifica que todos los campos obligatorios estén presentes.', SQLERRM;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger after signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

COMMENT ON FUNCTION public.handle_new_user() IS 
'Crea automáticamente un perfil en public.profiles cuando se registra un nuevo usuario en auth.users. Todos los campos obligatorios deben enviarse en raw_user_meta_data durante el registro.';

-- RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tournament_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tournaments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.match_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clubs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;