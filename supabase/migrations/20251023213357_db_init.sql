CREATE TYPE match_status AS ENUM ('scheduled', 'finished');
CREATE TYPE payment_method AS ENUM ('cash', 'wire_transfer');
CREATE TYPE payment_status AS ENUM ('pending', 'paid', 'cancelled');
CREATE TYPE player_backhand_type AS ENUM ('one_handed', 'two_handed');
CREATE TYPE player_gender AS ENUM ('male', 'female');
CREATE TYPE player_skillful_hand AS ENUM ('right_handed', 'left_handed');
CREATE TYPE tour_gender AS ENUM ('men', 'women', 'mixed');
CREATE TYPE tournament_status AS ENUM ('registration_open', 'in_progress', 'draft', 'finished');
CREATE TYPE user_role AS ENUM ('player', 'admin');

-- Categories table (seed data required)
CREATE TABLE categories (
    category_id uuid DEFAULT gen_random_uuid(),
    name varchar(20) NOT NULL,
    category_order integer NOT NULL UNIQUE,
    description text,
    created_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_categories" PRIMARY KEY ("category_id")
);

-- Clubs table
CREATE TABLE clubs (
    club_id uuid DEFAULT gen_random_uuid(),
    club_name varchar(80) NOT NULL,
    image_url text,
    created_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_clubs" PRIMARY KEY ("club_id")
);

-- Profiles table (extends Supabase auth.users)
CREATE TABLE profiles (
    profile_id uuid DEFAULT gen_random_uuid(),
    user_role user_role NOT NULL DEFAULT 'player',
    first_name varchar(80) NOT NULL,
    last_name varchar(80) NOT NULL,
    gender player_gender NOT NULL,
    hand player_skillful_hand,
    backhand player_backhand_type,
    dni varchar(20) NOT NULL UNIQUE,
    phone varchar(20) NOT NULL,
    birth_date date NOT NULL,
    club_id uuid, -- FK to clubs
    image_url text,
    instagram_user varchar(50),
    created_at timestamptz NOT NULL DEFAULT NOW(),
    updated_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_profiles" PRIMARY KEY ("profile_id")
);

-- Tournaments table
CREATE TABLE tournaments (
    tournament_id uuid DEFAULT gen_random_uuid(),
    name varchar(255) NOT NULL,
    description text,
    gender tour_gender NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    registration_fee decimal(10, 2) NOT NULL,
    tournament_status tournament_status NOT NULL DEFAULT 'draft',
    created_at timestamptz NOT NULL DEFAULT NOW(),
    updated_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_tournaments" PRIMARY KEY ("tournament_id")
);

-- Tournament registrations table
CREATE TABLE tournament_registrations (
    registration_id uuid DEFAULT gen_random_uuid(),
    tournament_id uuid NOT NULL, -- FK to tournaments
    player_id uuid NOT NULL, -- FK to profiles
    category_id uuid NOT NULL, -- FK to categories
    payment_status payment_status NOT NULL DEFAULT 'pending',
    payment_method payment_method,
    registered_at timestamptz NOT NULL DEFAULT NOW(),
    paid_at timestamptz,
    CONSTRAINT "pk_tournament_registrations" PRIMARY KEY ("registration_id")
);

-- Memberships table
CREATE TABLE memberships (
    membership_id uuid DEFAULT gen_random_uuid(),
    player_id uuid NOT NULL, -- FK to profiles
    year integer NOT NULL,
    amount decimal(10, 2) NOT NULL,
    payment_status payment_status NOT NULL DEFAULT 'pending',
    payment_method payment_method,
    created_at timestamptz NOT NULL DEFAULT NOW(),
    paid_at timestamptz,
    CONSTRAINT "pk_memberships" PRIMARY KEY ("membership_id")
);

-- Matches table
CREATE TABLE matches (
    match_id uuid DEFAULT gen_random_uuid(),
    category_id uuid NOT NULL, -- FK to categories
    tournament_id uuid NOT NULL, -- FK to tournaments
    round text NOT NULL,
    match_number integer,
    player1_id uuid, -- FK to profiles (nullable for BYE)
    player2_id uuid, -- FK to profiles (nullable for BYE)
    is_bye boolean NOT NULL DEFAULT false,
    scheduled_at timestamptz,
    court text,
    match_status match_status NOT NULL DEFAULT 'scheduled',
    created_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_matches" PRIMARY KEY ("match_id")
);

-- Match results table
CREATE TABLE match_results (
    result_id uuid DEFAULT gen_random_uuid(),
    match_id uuid NOT NULL UNIQUE, -- FK to matches (1:1 relationship)
    winner_id uuid NOT NULL, -- FK to profiles
    set1_player1_score integer NOT NULL,
    set1_player2_score integer NOT NULL,
    set2_player1_score integer NOT NULL,
    set2_player2_score integer NOT NULL,
    set3_player1_score integer, -- Nullable (best of 3)
    set3_player2_score integer, -- Nullable (best of 3)
    created_at timestamptz NOT NULL DEFAULT NOW(),
    CONSTRAINT "pk_match_results" PRIMARY KEY ("result_id")
);

-- Profiles foreign keys
ALTER TABLE profiles 
    ADD CONSTRAINT fk_profiles_clubs 
    FOREIGN KEY(club_id) REFERENCES clubs(club_id) ON DELETE SET NULL;

-- Tournament registrations foreign keys
ALTER TABLE tournament_registrations 
    ADD CONSTRAINT fk_tournament_registrations_tournaments 
    FOREIGN KEY(tournament_id) REFERENCES tournaments(tournament_id) ON DELETE CASCADE;

ALTER TABLE tournament_registrations 
    ADD CONSTRAINT fk_tournament_registrations_profiles 
    FOREIGN KEY(player_id) REFERENCES profiles(profile_id) ON DELETE CASCADE;

ALTER TABLE tournament_registrations 
    ADD CONSTRAINT fk_tournament_registrations_categories 
    FOREIGN KEY(category_id) REFERENCES categories(category_id) ON DELETE RESTRICT;

-- Memberships foreign keys
ALTER TABLE memberships 
    ADD CONSTRAINT fk_memberships_profiles 
    FOREIGN KEY(player_id) REFERENCES profiles(profile_id) ON DELETE CASCADE;

-- Matches foreign keys
ALTER TABLE matches 
    ADD CONSTRAINT fk_matches_categories 
    FOREIGN KEY(category_id) REFERENCES categories(category_id) ON DELETE RESTRICT;

ALTER TABLE matches 
    ADD CONSTRAINT fk_matches_tournaments 
    FOREIGN KEY(tournament_id) REFERENCES tournaments(tournament_id) ON DELETE CASCADE;

ALTER TABLE matches 
    ADD CONSTRAINT fk_matches_player1_profiles 
    FOREIGN KEY(player1_id) REFERENCES profiles(profile_id) ON DELETE SET NULL;

ALTER TABLE matches 
    ADD CONSTRAINT fk_matches_player2_profiles 
    FOREIGN KEY(player2_id) REFERENCES profiles(profile_id) ON DELETE SET NULL;

-- Match results foreign keys
ALTER TABLE match_results 
    ADD CONSTRAINT fk_match_results_matches 
    FOREIGN KEY(match_id) REFERENCES matches(match_id) ON DELETE CASCADE;

ALTER TABLE match_results 
    ADD CONSTRAINT fk_match_results_winner 
    FOREIGN KEY(winner_id) REFERENCES profiles(profile_id) ON DELETE RESTRICT;


-- Prevent duplicate registrations for same tournament/player/category
ALTER TABLE tournament_registrations 
    ADD CONSTRAINT unique_tournament_player_category 
    UNIQUE (tournament_id, player_id, category_id);

-- Prevent duplicate memberships for same player/year
ALTER TABLE memberships 
    ADD CONSTRAINT unique_player_year 
    UNIQUE (player_id, year);

-- Tournament dates validation
ALTER TABLE tournaments 
    ADD CONSTRAINT check_tournament_dates 
    CHECK (end_date >= start_date);

-- Registration fee must be non-negative
ALTER TABLE tournaments 
    ADD CONSTRAINT check_registration_fee_positive 
    CHECK (registration_fee >= 0);

-- Membership amount must be non-negative
ALTER TABLE memberships 
    ADD CONSTRAINT check_membership_amount_positive 
    CHECK (amount >= 0);

-- Match results: validate tennis scores (0-7 for regular sets, 0-13 for tiebreak edge cases)
ALTER TABLE match_results 
    ADD CONSTRAINT check_set_scores_valid 
    CHECK (
        set1_player1_score >= 0 AND set1_player1_score <= 13 AND
        set1_player2_score >= 0 AND set1_player2_score <= 13 AND
        set2_player1_score >= 0 AND set2_player1_score <= 13 AND
        set2_player2_score >= 0 AND set2_player2_score <= 13 AND
        (set3_player1_score IS NULL OR (set3_player1_score >= 0 AND set3_player1_score <= 13)) AND
        (set3_player2_score IS NULL OR (set3_player2_score >= 0 AND set3_player2_score <= 13))
    );

-- Match results: set3 must be NULL in both columns or populated in both
ALTER TABLE match_results 
    ADD CONSTRAINT check_set3_consistency 
    CHECK (
        (set3_player1_score IS NULL AND set3_player2_score IS NULL) OR
        (set3_player1_score IS NOT NULL AND set3_player2_score IS NOT NULL)
    );

-- Matches: BYE logic validation
ALTER TABLE matches 
    ADD CONSTRAINT check_bye_logic 
    CHECK (
        (is_bye = false) OR 
        (is_bye = true AND player2_id IS NULL)
    );


-- Profiles indexes
CREATE INDEX idx_profiles_dni ON profiles(dni);
CREATE INDEX idx_profiles_club_id ON profiles(club_id);
CREATE INDEX idx_profiles_user_role ON profiles(user_role);

-- Tournament registrations indexes
CREATE INDEX idx_tournament_registrations_tournament ON tournament_registrations(tournament_id);
CREATE INDEX idx_tournament_registrations_player ON tournament_registrations(player_id);
CREATE INDEX idx_tournament_registrations_category ON tournament_registrations(category_id);
CREATE INDEX idx_tournament_registrations_payment_status ON tournament_registrations(payment_status);

-- Composite index for common query: find paid registrations by tournament
CREATE INDEX idx_tournament_registrations_tournament_status 
    ON tournament_registrations(tournament_id, payment_status);

-- Matches indexes
CREATE INDEX idx_matches_tournament ON matches(tournament_id);
CREATE INDEX idx_matches_category ON matches(category_id);
CREATE INDEX idx_matches_player1 ON matches(player1_id);
CREATE INDEX idx_matches_player2 ON matches(player2_id);
CREATE INDEX idx_matches_status ON matches(match_status);

-- Composite index for fixture queries
CREATE INDEX idx_matches_tournament_category_status 
    ON matches(tournament_id, category_id, match_status);

-- Memberships indexes
CREATE INDEX idx_memberships_player ON memberships(player_id);
CREATE INDEX idx_memberships_year ON memberships(year);
CREATE INDEX idx_memberships_payment_status ON memberships(payment_status);

-- Composite index for membership validation: find paid memberships by player/year
CREATE INDEX idx_memberships_player_year_status 
    ON memberships(player_id, year, payment_status);


-- Function: Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function: Auto-update paid_at when payment_status changes to 'paid'
CREATE OR REPLACE FUNCTION set_paid_at_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    -- If status changes to 'paid' and paid_at is NULL, set timestamp
    IF NEW.payment_status = 'paid' AND OLD.payment_status != 'paid' AND NEW.paid_at IS NULL THEN
        NEW.paid_at = NOW();
    END IF;
    
    -- If status changes from 'paid' to something else, clear paid_at
    IF NEW.payment_status != 'paid' AND OLD.payment_status = 'paid' THEN
        NEW.paid_at = NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function: Validate membership before tournament registration
CREATE OR REPLACE FUNCTION check_membership_before_registration()
RETURNS TRIGGER AS $$
DECLARE
    current_year INTEGER;
    membership_exists BOOLEAN;
BEGIN
    current_year := EXTRACT(YEAR FROM CURRENT_DATE);
    
    SELECT EXISTS (
        SELECT 1 
        FROM memberships 
        WHERE player_id = NEW.player_id 
            AND year = current_year
            AND payment_status = 'paid'
    ) INTO membership_exists;
    
    IF NOT membership_exists THEN
        RAISE EXCEPTION 'Los jugadores no pueden inscribirse a torneos de la asociación si no tienen paga la afiliación del año %', current_year;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Auto-update updated_at on profiles
CREATE TRIGGER set_updated_at_profiles
    BEFORE UPDATE ON profiles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Auto-update updated_at on tournaments
CREATE TRIGGER set_updated_at_tournaments
    BEFORE UPDATE ON tournaments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Auto-update paid_at on memberships
CREATE TRIGGER set_paid_at_memberships
    BEFORE UPDATE ON memberships
    FOR EACH ROW
    EXECUTE FUNCTION set_paid_at_timestamp();

-- Auto-update paid_at on tournament registrations
CREATE TRIGGER set_paid_at_tournament_registrations
    BEFORE UPDATE ON tournament_registrations
    FOR EACH ROW
    EXECUTE FUNCTION set_paid_at_timestamp();

-- Validate membership before tournament registration
CREATE TRIGGER validate_membership_before_registration
    BEFORE INSERT ON tournament_registrations
    FOR EACH ROW
    EXECUTE FUNCTION check_membership_before_registration();

COMMENT ON TABLE profiles IS 'User profiles extending Supabase auth.users';
COMMENT ON TABLE tournaments IS 'Torneos de tenis organizados por la asociación';
COMMENT ON TABLE tournament_registrations IS 'Inscripciones de jugadores a torneos con seguimiento de pagos';
COMMENT ON TABLE memberships IS 'Afiliación de jugadores a la asociación con seguimiento de pagos';
COMMENT ON TABLE matches IS 'Partidos individuales pertenecientes al fixture del torneo'; 
COMMENT ON TABLE match_results IS 'Resultado de los partidos, incluyendo scores y ganador';
COMMENT ON TABLE categories IS 'Categorias de los torneos';
COMMENT ON TABLE clubs IS 'Clubes de tenis en la provincia';

COMMENT ON COLUMN matches.is_bye IS 'Indica si el partido fue por BYE';
COMMENT ON COLUMN profiles.dni IS 'Documento Nacional Argentino';
COMMENT ON COLUMN tournament_registrations.payment_status IS 'Estado del pago: pendiente (esperando la confirmación del admin), pagado o cancelado';
COMMENT ON COLUMN memberships.payment_status IS 'Estado del pago: pendiente (esperando la confirmación del admin), pagado o cancelado';

COMMENT ON FUNCTION check_membership_before_registration() IS 
'Valida que el jugador tenga la afiliación pagada para el año actual antes de permitir su inscripción a un torneo';

COMMENT ON FUNCTION update_updated_at_column() IS 
'Actualiza automáticamente el campo updated_at con el timestamp actual cuando se modifica un registro';

COMMENT ON FUNCTION set_paid_at_timestamp() IS 
'Actualiza automáticamente el campo paid_at cuando payment_status cambia a paid, y lo limpia cuando cambia a otro estado';