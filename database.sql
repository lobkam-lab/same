-- ═══════════════════════════════════════════════════════════════
-- CLASSE BOARD — database.sql
-- Base de données complète pour la gestion des utilisateurs
-- Version 2.0
-- ═══════════════════════════════════════════════════════════════

-- Créer et sélectionner la base de données
CREATE DATABASE IF NOT EXISTS classeboard CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE classeboard;

-- ─────────────────────────────────────────────────────────────
-- TABLE : etablissements
-- Écoles, lycées, universités utilisant la plateforme
-- ─────────────────────────────────────────────────────────────
CREATE TABLE etablissements (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nom           VARCHAR(200)  NOT NULL,
    type          ENUM('lycee','college','universite','ecole_superieure','autre') DEFAULT 'autre',
    ville         VARCHAR(100)  NOT NULL,
    pays          VARCHAR(100)  NOT NULL DEFAULT 'France',
    code_postal   VARCHAR(20),
    email_contact VARCHAR(255),
    telephone     VARCHAR(30),
    logo_url      VARCHAR(500),
    site_web      VARCHAR(500),
    actif         BOOLEAN       NOT NULL DEFAULT TRUE,
    cree_le       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    INDEX idx_etab_actif (actif),
    INDEX idx_etab_ville (ville)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : utilisateurs
-- Tous les comptes (admin, enseignant, élève, invité)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE utilisateurs (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    etablissement_id    INT UNSIGNED,

    -- Identité
    prenom              VARCHAR(100)  NOT NULL,
    nom                 VARCHAR(100)  NOT NULL,
    email               VARCHAR(255)  NOT NULL,
    telephone           VARCHAR(30),
    avatar_url          VARCHAR(500),
    bio                 TEXT,

    -- Authentification
    mot_de_passe_hash   VARCHAR(255)  NOT NULL,
    role                ENUM('super_admin','admin','enseignant','eleve','invite') NOT NULL DEFAULT 'eleve',
    statut              ENUM('actif','inactif','banni','en_attente') NOT NULL DEFAULT 'en_attente',

    -- Sécurité
    email_verifie       BOOLEAN       NOT NULL DEFAULT FALSE,
    token_verification  VARCHAR(255)  NULL,
    token_reset_mdp     VARCHAR(255)  NULL,
    token_reset_expire  DATETIME      NULL,
    deux_facteurs       BOOLEAN       NOT NULL DEFAULT FALSE,
    deux_facteurs_secret VARCHAR(100) NULL,
    tentatives_echouees TINYINT UNSIGNED NOT NULL DEFAULT 0,
    bloque_jusqu_a      DATETIME      NULL,
    derniere_connexion  DATETIME      NULL,
    ip_derniere_connexion VARCHAR(45) NULL,

    -- Préférences
    langue              VARCHAR(10)   NOT NULL DEFAULT 'fr',
    theme               ENUM('clair','sombre','auto') NOT NULL DEFAULT 'auto',
    notifications_email BOOLEAN       NOT NULL DEFAULT TRUE,
    notifications_push  BOOLEAN       NOT NULL DEFAULT FALSE,

    -- Dates
    cree_le             DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uk_email (email),
    FOREIGN KEY (etablissement_id) REFERENCES etablissements(id) ON DELETE SET NULL,
    INDEX idx_user_role (role),
    INDEX idx_user_statut (statut),
    INDEX idx_user_etab (etablissement_id),
    INDEX idx_user_email_verifie (email_verifie)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : sessions
-- Sessions de connexion actives
-- ─────────────────────────────────────────────────────────────
CREATE TABLE sessions (
    id              VARCHAR(128)  PRIMARY KEY,
    utilisateur_id  INT UNSIGNED  NOT NULL,
    ip_adresse      VARCHAR(45)   NOT NULL,
    user_agent      TEXT,
    donnees         JSON,
    expire_le       DATETIME      NOT NULL,
    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    derniere_activite DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    INDEX idx_session_user (utilisateur_id),
    INDEX idx_session_expire (expire_le)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : tableaux (boards)
-- Les espaces collaboratifs créés par les utilisateurs
-- ─────────────────────────────────────────────────────────────
CREATE TABLE tableaux (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    proprietaire_id     INT UNSIGNED  NOT NULL,
    etablissement_id    INT UNSIGNED,

    titre               VARCHAR(200)  NOT NULL,
    description         TEXT,
    slug                VARCHAR(220)  NOT NULL,
    code_acces          VARCHAR(20),

    -- Apparence
    couleur             VARCHAR(7)    NOT NULL DEFAULT '#C8A96E',
    emoji               VARCHAR(10)   DEFAULT '📌',
    modele              VARCHAR(50),
    image_couverture    VARCHAR(500),

    -- Accès
    visibilite          ENUM('public','prive','classe','lien') NOT NULL DEFAULT 'prive',
    autoriser_commentaires BOOLEAN NOT NULL DEFAULT TRUE,
    autoriser_contributions BOOLEAN NOT NULL DEFAULT TRUE,

    -- Statistiques
    vues                INT UNSIGNED  NOT NULL DEFAULT 0,
    nb_cartes           INT UNSIGNED  NOT NULL DEFAULT 0,
    nb_membres          INT UNSIGNED  NOT NULL DEFAULT 0,

    -- États
    archiver            BOOLEAN       NOT NULL DEFAULT FALSE,
    epingle             BOOLEAN       NOT NULL DEFAULT FALSE,

    -- Dates
    cree_le             DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uk_slug (slug),
    FOREIGN KEY (proprietaire_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (etablissement_id) REFERENCES etablissements(id) ON DELETE SET NULL,
    INDEX idx_tableau_proprio (proprietaire_id),
    INDEX idx_tableau_slug (slug),
    INDEX idx_tableau_visib (visibilite),
    INDEX idx_tableau_archive (archiver)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : tableau_membres
-- Relation utilisateurs ↔ tableaux
-- ─────────────────────────────────────────────────────────────
CREATE TABLE tableau_membres (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tableau_id      INT UNSIGNED  NOT NULL,
    utilisateur_id  INT UNSIGNED  NOT NULL,
    role            ENUM('proprietaire','moderateur','contributeur','lecteur') NOT NULL DEFAULT 'lecteur',
    invite_par      INT UNSIGNED,
    accepte         BOOLEAN       NOT NULL DEFAULT FALSE,
    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE KEY uk_tableau_membre (tableau_id, utilisateur_id),
    FOREIGN KEY (tableau_id) REFERENCES tableaux(id) ON DELETE CASCADE,
    FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (invite_par) REFERENCES utilisateurs(id) ON DELETE SET NULL,
    INDEX idx_tm_user (utilisateur_id),
    INDEX idx_tm_tableau (tableau_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : cartes
-- Contenus publiés sur un tableau (notes, liens, fichiers…)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE cartes (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tableau_id      INT UNSIGNED  NOT NULL,
    auteur_id       INT UNSIGNED  NOT NULL,
    parent_id       INT UNSIGNED  NULL,  -- Pour les sous-cartes

    titre           VARCHAR(300)  NOT NULL,
    contenu         LONGTEXT,
    type            ENUM('texte','image','video','lien','fichier','sondage','tache') NOT NULL DEFAULT 'texte',
    couleur_bande   VARCHAR(7)    DEFAULT '#C8A96E',
    etiquette       VARCHAR(50),

    -- Médias
    media_url       VARCHAR(500),
    media_thumb     VARCHAR(500),
    media_nom       VARCHAR(255),
    media_taille    BIGINT UNSIGNED,
    media_type_mime VARCHAR(100),

    -- Métadonnées
    position_x      FLOAT,
    position_y      FLOAT,
    ordre           INT UNSIGNED  NOT NULL DEFAULT 0,
    epingle         BOOLEAN       NOT NULL DEFAULT FALSE,

    -- Engagement
    nb_vues         INT UNSIGNED  NOT NULL DEFAULT 0,
    nb_likes        INT UNSIGNED  NOT NULL DEFAULT 0,
    nb_commentaires INT UNSIGNED  NOT NULL DEFAULT 0,

    -- États
    brouillon       BOOLEAN       NOT NULL DEFAULT FALSE,
    supprime        BOOLEAN       NOT NULL DEFAULT FALSE,
    supprime_le     DATETIME      NULL,

    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (tableau_id) REFERENCES tableaux(id) ON DELETE CASCADE,
    FOREIGN KEY (auteur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_id) REFERENCES cartes(id) ON DELETE CASCADE,
    INDEX idx_carte_tableau (tableau_id),
    INDEX idx_carte_auteur (auteur_id),
    INDEX idx_carte_type (type),
    INDEX idx_carte_supprime (supprime),
    INDEX idx_carte_ordre (ordre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : commentaires
-- Commentaires sur les cartes
-- ─────────────────────────────────────────────────────────────
CREATE TABLE commentaires (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    carte_id        INT UNSIGNED  NOT NULL,
    auteur_id       INT UNSIGNED  NOT NULL,
    parent_id       INT UNSIGNED  NULL,

    contenu         TEXT          NOT NULL,
    nb_likes        INT UNSIGNED  NOT NULL DEFAULT 0,
    modere          BOOLEAN       NOT NULL DEFAULT FALSE,
    supprime        BOOLEAN       NOT NULL DEFAULT FALSE,

    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (carte_id) REFERENCES cartes(id) ON DELETE CASCADE,
    FOREIGN KEY (auteur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_id) REFERENCES commentaires(id) ON DELETE CASCADE,
    INDEX idx_comm_carte (carte_id),
    INDEX idx_comm_auteur (auteur_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : likes (réactions)
-- Likes sur cartes et commentaires
-- ─────────────────────────────────────────────────────────────
CREATE TABLE likes (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    utilisateur_id  INT UNSIGNED  NOT NULL,
    cible_type      ENUM('carte','commentaire') NOT NULL,
    cible_id        INT UNSIGNED  NOT NULL,
    reaction        ENUM('like','heart','bravo','idee') NOT NULL DEFAULT 'like',
    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE KEY uk_like (utilisateur_id, cible_type, cible_id),
    FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    INDEX idx_like_cible (cible_type, cible_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : notifications
-- Notifications envoyées aux utilisateurs
-- ─────────────────────────────────────────────────────────────
CREATE TABLE notifications (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    destinataire_id INT UNSIGNED  NOT NULL,
    expediteur_id   INT UNSIGNED,

    type            ENUM(
        'invitation_tableau','carte_ajoutee','commentaire','like',
        'mention','devoir_rendu','rappel_deadline','systeme'
    ) NOT NULL,

    titre           VARCHAR(200)  NOT NULL,
    message         TEXT          NOT NULL,
    url_action      VARCHAR(500),
    lu              BOOLEAN       NOT NULL DEFAULT FALSE,
    lu_le           DATETIME      NULL,

    -- Données contextuelle
    meta            JSON,

    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (destinataire_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (expediteur_id) REFERENCES utilisateurs(id) ON DELETE SET NULL,
    INDEX idx_notif_dest (destinataire_id, lu),
    INDEX idx_notif_date (cree_le)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : journaux_activite (audit logs)
-- Historique de toutes les actions importantes
-- ─────────────────────────────────────────────────────────────
CREATE TABLE journaux_activite (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    utilisateur_id  INT UNSIGNED,

    action          VARCHAR(100)  NOT NULL,  -- ex: 'user.login', 'board.create'
    entite_type     VARCHAR(50),             -- ex: 'tableau', 'carte'
    entite_id       INT UNSIGNED,

    description     TEXT,
    donnees_avant   JSON,
    donnees_apres   JSON,

    ip_adresse      VARCHAR(45),
    user_agent      VARCHAR(500),
    severite        ENUM('info','attention','erreur','critique') NOT NULL DEFAULT 'info',

    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id) ON DELETE SET NULL,
    INDEX idx_log_user (utilisateur_id),
    INDEX idx_log_action (action),
    INDEX idx_log_date (cree_le),
    INDEX idx_log_severite (severite)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : abonnements / plans
-- Plans tarifaires des établissements
-- ─────────────────────────────────────────────────────────────
CREATE TABLE abonnements (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    etablissement_id    INT UNSIGNED  NOT NULL UNIQUE,

    plan                ENUM('gratuit','starter','pro','entreprise') NOT NULL DEFAULT 'gratuit',
    statut              ENUM('actif','suspendu','expire','annule') NOT NULL DEFAULT 'actif',

    max_utilisateurs    INT UNSIGNED  NOT NULL DEFAULT 50,
    max_tableaux        INT UNSIGNED  NOT NULL DEFAULT 10,
    stockage_mo         INT UNSIGNED  NOT NULL DEFAULT 512,

    date_debut          DATE          NOT NULL DEFAULT (CURRENT_DATE),
    date_fin            DATE,
    renouvellement_auto BOOLEAN       NOT NULL DEFAULT FALSE,

    stripe_customer_id  VARCHAR(100),
    stripe_sub_id       VARCHAR(100),
    prix_mensuel_eur    DECIMAL(8,2),

    cree_le             DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    mis_a_jour          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (etablissement_id) REFERENCES etablissements(id) ON DELETE CASCADE,
    INDEX idx_abo_plan (plan),
    INDEX idx_abo_statut (statut)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : signalements
-- Signalements de contenus inappropriés
-- ─────────────────────────────────────────────────────────────
CREATE TABLE signalements (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    signaleur_id    INT UNSIGNED  NOT NULL,
    traite_par      INT UNSIGNED,

    cible_type      ENUM('carte','commentaire','utilisateur','tableau') NOT NULL,
    cible_id        INT UNSIGNED  NOT NULL,

    motif           ENUM('spam','inapproprie','harcelement','droits_auteur','autre') NOT NULL,
    description     TEXT,

    statut          ENUM('en_attente','examine','resolu','rejete') NOT NULL DEFAULT 'en_attente',
    resolution      TEXT,

    cree_le         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    traite_le       DATETIME      NULL,

    FOREIGN KEY (signaleur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE,
    FOREIGN KEY (traite_par) REFERENCES utilisateurs(id) ON DELETE SET NULL,
    INDEX idx_signal_statut (statut),
    INDEX idx_signal_cible (cible_type, cible_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─────────────────────────────────────────────────────────────
-- TABLE : statistiques_quotidiennes
-- Métriques agrégées par jour (pour tableaux de bord)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE statistiques_quotidiennes (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    date_stat           DATE          NOT NULL,

    nb_utilisateurs_actifs INT UNSIGNED NOT NULL DEFAULT 0,
    nb_nouveaux_inscrits   INT UNSIGNED NOT NULL DEFAULT 0,
    nb_connexions          INT UNSIGNED NOT NULL DEFAULT 0,
    nb_tableaux_crees      INT UNSIGNED NOT NULL DEFAULT 0,
    nb_cartes_ajoutees     INT UNSIGNED NOT NULL DEFAULT 0,
    nb_commentaires        INT UNSIGNED NOT NULL DEFAULT 0,
    stockage_utilise_mo    DECIMAL(10,2) NOT NULL DEFAULT 0,

    UNIQUE KEY uk_date (date_stat),
    INDEX idx_stat_date (date_stat)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ═══════════════════════════════════════════════════════════════
-- DONNÉES INITIALES DE DÉMONSTRATION
-- ═══════════════════════════════════════════════════════════════

-- Établissements de démonstration
INSERT INTO etablissements (nom, type, ville, pays, email_contact) VALUES
('Lycée Victor Hugo',        'lycee',          'Paris',       'France', 'contact@lycee-victor-hugo.fr'),
('Université Paris-Sorbonne','universite',     'Paris',       'France', 'contact@sorbonne.fr'),
('École Supérieure du Numérique','ecole_superieure','Lyon',   'France', 'contact@esn.fr'),
('Collège Jules Verne',      'college',        'Nantes',      'France', 'contact@college-julesverne.fr'),
('Institut National Polytechnique','universite','Toulouse',   'France', 'contact@inp.fr');

-- Super Admin
INSERT INTO utilisateurs
    (etablissement_id, prenom, nom, email, mot_de_passe_hash, role, statut, email_verifie, langue)
VALUES
    (1, 'Super', 'Admin', 'admin@classeboard.fr',
     '$2y$12$PLACEHOLDER_HASH_SUPER_ADMIN', 'super_admin', 'actif', TRUE, 'fr');

-- Administrateurs
INSERT INTO utilisateurs
    (etablissement_id, prenom, nom, email, mot_de_passe_hash, role, statut, email_verifie)
VALUES
    (1, 'Sophie',  'Martin',    'sophie.martin@classeboard.fr',  '$2y$12$PLACEHOLDER_HASH_1', 'admin',      'actif', TRUE),
    (2, 'Thomas',  'Bernard',   'thomas.bernard@classeboard.fr', '$2y$12$PLACEHOLDER_HASH_2', 'admin',      'actif', TRUE);

-- Enseignants
INSERT INTO utilisateurs
    (etablissement_id, prenom, nom, email, mot_de_passe_hash, role, statut, email_verifie)
VALUES
    (1, 'Marie',    'Dubois',    'marie.dubois@lycee-vh.fr',     '$2y$12$PLACEHOLDER_HASH_3', 'enseignant', 'actif', TRUE),
    (1, 'Jean',     'Moreau',    'jean.moreau@lycee-vh.fr',      '$2y$12$PLACEHOLDER_HASH_4', 'enseignant', 'actif', TRUE),
    (2, 'Claire',   'Petit',     'claire.petit@sorbonne.fr',     '$2y$12$PLACEHOLDER_HASH_5', 'enseignant', 'actif', TRUE),
    (3, 'Nicolas',  'Lefebvre',  'n.lefebvre@esn.fr',            '$2y$12$PLACEHOLDER_HASH_6', 'enseignant', 'actif', TRUE);

-- Élèves
INSERT INTO utilisateurs
    (etablissement_id, prenom, nom, email, mot_de_passe_hash, role, statut, email_verifie)
VALUES
    (1, 'Lucas',    'Richard',   'lucas.richard@eleve.fr',       '$2y$12$PLACEHOLDER_HASH_7', 'eleve', 'actif', TRUE),
    (1, 'Emma',     'Simon',     'emma.simon@eleve.fr',          '$2y$12$PLACEHOLDER_HASH_8', 'eleve', 'actif', TRUE),
    (1, 'Hugo',     'Laurent',   'hugo.laurent@eleve.fr',        '$2y$12$PLACEHOLDER_HASH_9', 'eleve', 'actif', FALSE),
    (2, 'Léa',      'Dupont',    'lea.dupont@eleve.fr',          '$2y$12$PLACEHOLDER_HASH_10','eleve', 'actif', TRUE),
    (2, 'Antoine',  'Garcia',    'antoine.garcia@eleve.fr',      '$2y$12$PLACEHOLDER_HASH_11','eleve', 'en_attente', FALSE),
    (3, 'Camille',  'Roux',      'camille.roux@eleve.fr',        '$2y$12$PLACEHOLDER_HASH_12','eleve', 'actif', TRUE);

-- Abonnements
INSERT INTO abonnements (etablissement_id, plan, max_utilisateurs, max_tableaux, stockage_mo, prix_mensuel_eur) VALUES
(1, 'pro',        200, 100, 10240, 49.00),
(2, 'entreprise', 999, 999, 51200, 199.00),
(3, 'starter',    50,  25,  2048,  19.00),
(4, 'gratuit',    50,  10,  512,   0.00),
(5, 'starter',    50,  25,  2048,  19.00);

-- Tableaux de démonstration
INSERT INTO tableaux (proprietaire_id, etablissement_id, titre, description, slug, visibilite, couleur) VALUES
(4, 1, 'Projet Littérature — Les Misérables', 'Analyse collaborative du roman de Victor Hugo.', 'litterature-les-miserables', 'classe', '#C8A96E'),
(4, 1, 'Histoire — Révolution Française',     'Ressources et notes pour le chapitre Révolution.', 'histoire-revolution-francaise', 'classe', '#A9C4C8'),
(5, 1, 'Mathématiques Terminale',             'Exercices et corrections — algèbre et analyse.', 'maths-terminale', 'prive', '#B4C8A9'),
(6, 2, 'Séminaire Littérature Contemporaine', 'Tableau partagé du séminaire du Pr. Petit.', 'seminaire-litterature-cts', 'public', '#C8A9BC');

-- Statistiques de demo
INSERT INTO statistiques_quotidiennes (date_stat, nb_utilisateurs_actifs, nb_nouveaux_inscrits, nb_connexions, nb_tableaux_crees, nb_cartes_ajoutees, nb_commentaires) VALUES
(CURDATE() - INTERVAL 6 DAY,  42, 8,  89, 3, 15, 22),
(CURDATE() - INTERVAL 5 DAY,  55, 12, 114, 5, 27, 38),
(CURDATE() - INTERVAL 4 DAY,  61, 5,  128, 2, 33, 44),
(CURDATE() - INTERVAL 3 DAY,  48, 9,  103, 4, 21, 31),
(CURDATE() - INTERVAL 2 DAY,  73, 15, 156, 7, 41, 60),
(CURDATE() - INTERVAL 1 DAY,  68, 10, 142, 6, 38, 52),
(CURDATE(),                   81, 18, 170, 9, 46, 67);


-- ═══════════════════════════════════════════════════════════════
-- VUES (VIEWS) — Requêtes précalculées utiles
-- ═══════════════════════════════════════════════════════════════

-- Vue : résumé de chaque utilisateur
CREATE VIEW vue_utilisateurs AS
SELECT
    u.id,
    u.prenom,
    u.nom,
    CONCAT(u.prenom, ' ', u.nom)  AS nom_complet,
    u.email,
    u.role,
    u.statut,
    u.email_verifie,
    u.derniere_connexion,
    u.cree_le,
    e.nom                         AS etablissement,
    e.ville                       AS ville_etab,
    COUNT(DISTINCT tm.tableau_id) AS nb_tableaux
FROM utilisateurs u
LEFT JOIN etablissements   e  ON e.id  = u.etablissement_id
LEFT JOIN tableau_membres  tm ON tm.utilisateur_id = u.id
GROUP BY u.id, e.nom, e.ville;


-- Vue : statistiques des tableaux
CREATE VIEW vue_tableaux AS
SELECT
    t.id,
    t.titre,
    t.slug,
    t.visibilite,
    t.vues,
    t.nb_cartes,
    t.nb_membres,
    t.archiver,
    t.cree_le,
    CONCAT(u.prenom, ' ', u.nom) AS proprietaire,
    e.nom                        AS etablissement
FROM tableaux t
JOIN utilisateurs  u ON u.id = t.proprietaire_id
LEFT JOIN etablissements e ON e.id = t.etablissement_id;


-- Vue : activité récente (7 derniers jours)
CREATE VIEW vue_activite_recente AS
SELECT
    j.id,
    j.action,
    j.entite_type,
    j.entite_id,
    j.description,
    j.severite,
    j.ip_adresse,
    j.cree_le,
    CONCAT(u.prenom, ' ', u.nom) AS utilisateur,
    u.email                      AS email_utilisateur,
    u.role                       AS role_utilisateur
FROM journaux_activite j
LEFT JOIN utilisateurs u ON u.id = j.utilisateur_id
WHERE j.cree_le >= DATE_SUB(NOW(), INTERVAL 7 DAY)
ORDER BY j.cree_le DESC;


-- ═══════════════════════════════════════════════════════════════
-- PROCÉDURES STOCKÉES
-- ═══════════════════════════════════════════════════════════════

DELIMITER $$

-- Bannir un utilisateur et invalider ses sessions
CREATE PROCEDURE bannir_utilisateur(
    IN p_user_id     INT UNSIGNED,
    IN p_admin_id    INT UNSIGNED,
    IN p_raison      TEXT
)
BEGIN
    UPDATE utilisateurs SET statut = 'banni' WHERE id = p_user_id;
    DELETE FROM sessions WHERE utilisateur_id = p_user_id;
    INSERT INTO journaux_activite (utilisateur_id, action, entite_type, entite_id, description, severite)
    VALUES (p_admin_id, 'user.ban', 'utilisateur', p_user_id, p_raison, 'attention');
END$$

-- Statistiques globales de la plateforme
CREATE PROCEDURE stats_globales()
BEGIN
    SELECT
        (SELECT COUNT(*) FROM utilisateurs WHERE statut = 'actif')         AS users_actifs,
        (SELECT COUNT(*) FROM utilisateurs WHERE statut = 'banni')         AS users_bannis,
        (SELECT COUNT(*) FROM utilisateurs WHERE cree_le >= CURDATE())     AS nouveaux_aujourd_hui,
        (SELECT COUNT(*) FROM tableaux WHERE archiver = FALSE)             AS tableaux_actifs,
        (SELECT COUNT(*) FROM cartes WHERE supprime = FALSE)               AS cartes_actives,
        (SELECT COUNT(*) FROM sessions WHERE expire_le > NOW())            AS sessions_actives,
        (SELECT COUNT(*) FROM signalements WHERE statut = 'en_attente')    AS signalements_en_attente,
        (SELECT COUNT(*) FROM etablissements WHERE actif = TRUE)           AS etablissements;
END$$

DELIMITER ;


-- ═══════════════════════════════════════════════════════════════
-- INDEX COMPOSITES supplémentaires (performance)
-- ═══════════════════════════════════════════════════════════════
CREATE INDEX idx_user_role_statut  ON utilisateurs(role, statut);
CREATE INDEX idx_carte_tableau_ord ON cartes(tableau_id, ordre, supprime);
CREATE INDEX idx_notif_dest_lu     ON notifications(destinataire_id, lu, cree_le);


-- ═══════════════════════════════════════════════════════════════
-- FIN DU SCRIPT
-- Classe Board Database v2.0 — © 2025
-- ═══════════════════════════════════════════════════════════════
