-- PROFILES:
-- Los usuarios pueden ver su propio perfil
CREATE POLICY "users_view_own_profile"
  ON public.profiles
  FOR SELECT
  USING (auth.uid() = profile_id);

-- Los usuarios pueden actualizar su propio perfil (excepto user_role)
CREATE POLICY "users_update_own_profile"
  ON public.profiles
  FOR UPDATE
  USING (auth.uid() = profile_id)
  WITH CHECK (
    auth.uid() = profile_id 
    AND user_role = (SELECT user_role FROM profiles WHERE profile_id = auth.uid())
  );

-- Los admins pueden ver todos los perfiles
CREATE POLICY "admins_view_all_profiles"
  ON public.profiles
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );

-- Los admins pueden actualizar cualquier perfil
CREATE POLICY "admins_update_all_profiles"
  ON public.profiles
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );

-- Los jugadores pueden ver perfiles de otros jugadores (para fixture, rankings, etc)
CREATE POLICY "players_view_other_players"
  ON public.profiles
  FOR SELECT
  USING (auth.uid() IS NOT NULL); -- Cualquier usuario autenticado puede ver perfiles


-- MEMBERSHIPS:
-- Los usuarios pueden ver sus propias membresías
CREATE POLICY "users_view_own_memberships"
  ON public.memberships
  FOR SELECT
  USING (auth.uid() = player_id);

-- Los admins pueden ver todas las membresías
CREATE POLICY "admins_view_all_memberships"
  ON public.memberships
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );

-- Los admins pueden crear, actualizar y eliminar membresías
CREATE POLICY "admins_manage_memberships"
  ON public.memberships
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- TOURNAMENT_REGISTRATIONS: 
-- Los usuarios pueden ver sus propias inscripciones
CREATE POLICY "users_view_own_registrations"
  ON public.tournament_registrations
  FOR SELECT
  USING (auth.uid() = player_id);

-- Los usuarios pueden inscribirse a torneos
CREATE POLICY "users_create_own_registrations"
  ON public.tournament_registrations
  FOR INSERT
  WITH CHECK (auth.uid() = player_id);

-- Los usuarios pueden cancelar sus propias inscripciones (solo si están pendientes)
CREATE POLICY "users_cancel_own_registrations"
  ON public.tournament_registrations
  FOR UPDATE
  USING (
    auth.uid() = player_id 
    AND payment_status = 'pending'
  )
  WITH CHECK (
    auth.uid() = player_id 
    AND payment_status IN ('pending', 'cancelled')
  );

-- Los admins pueden ver todas las inscripciones
CREATE POLICY "admins_view_all_registrations"
  ON public.tournament_registrations
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );

-- Los admins pueden gestionar todas las inscripciones
CREATE POLICY "admins_manage_registrations"
  ON public.tournament_registrations
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- TOURNAMENTS: 
-- Todos los usuarios autenticados pueden ver torneos
CREATE POLICY "authenticated_view_tournaments"
  ON public.tournaments
  FOR SELECT
  USING (auth.uid() IS NOT NULL);

-- Solo admins pueden crear, actualizar y eliminar torneos
CREATE POLICY "admins_manage_tournaments"
  ON public.tournaments
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- MATCHES: 
-- Todos los usuarios autenticados pueden ver partidos
CREATE POLICY "authenticated_view_matches"
  ON public.matches
  FOR SELECT
  USING (auth.uid() IS NOT NULL);

-- Solo admins pueden gestionar partidos
CREATE POLICY "admins_manage_matches"
  ON public.matches
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- MATCH_RESULTS: 
-- Todos los usuarios autenticados pueden ver resultados
CREATE POLICY "authenticated_view_results"
  ON public.match_results
  FOR SELECT
  USING (auth.uid() IS NOT NULL);

-- Solo admins pueden gestionar resultados
CREATE POLICY "admins_manage_results"
  ON public.match_results
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- CLUBS:  (Solo lectura para todos)
CREATE POLICY "authenticated_view_clubs"
  ON public.clubs
  FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "admins_manage_clubs"
  ON public.clubs
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );


-- CATEGORIES:  (Solo lectura para todos)
CREATE POLICY "authenticated_view_categories"
  ON public.categories
  FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "admins_manage_categories"
  ON public.categories
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE profile_id = auth.uid() AND user_role = 'admin'
    )
  );