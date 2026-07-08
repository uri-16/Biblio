-- Active: 1774917532375@@127.0.0.1@3306@agri
-- ============================================================
--  PROJET FIN DE SEMESTRE - BD RELATIONNELLE M1 2025-2026
--  Sujet : Gestion d'une Bibliothèque
--  SGBD  : MySQL
--  Auteur: ATTOUWLA YAO JEAN-URIEL ET ANON AMONCOU DIOM SEBASTIEN
-- ============================================================

-- Création et sélection de la base de données
DROP DATABASE IF EXISTS bibliotheque;
CREATE DATABASE bibliotheque
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE bibliotheque;


-- ============================================================
-- PARTIE 1 : DDL — CRÉATION DES TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table PAYS
-- Un auteur est originaire d'un seul pays.
-- ------------------------------------------------------------
CREATE TABLE PAYS (
    PAY_ID   INT          NOT NULL AUTO_INCREMENT,
    Libelle  VARCHAR(100) NOT NULL,
    CONSTRAINT pk_pays PRIMARY KEY (PAY_ID),
    CONSTRAINT uq_pays_libelle UNIQUE (Libelle)
);

-- ------------------------------------------------------------
-- Table TYPE
-- Chaque livre appartient à un type (roman, poésie, etc.)
-- ------------------------------------------------------------
CREATE TABLE TYPE_LIVRE (
    TYP_ID  INT         NOT NULL AUTO_INCREMENT,
    Libelle VARCHAR(50) NOT NULL,
    CONSTRAINT pk_type PRIMARY KEY (TYP_ID),
    CONSTRAINT uq_type_libelle UNIQUE (Libelle)
);

-- ------------------------------------------------------------
-- Table AUTEUR
-- Un auteur est originaire d'un seul pays (1,1 côté Auteur).
-- Si le pays est supprimé → RESTRICT (on protège l'intégrité).
-- ------------------------------------------------------------
CREATE TABLE AUTEUR (
    AUT_ID          INT          NOT NULL AUTO_INCREMENT,
    Nom             VARCHAR(100) NOT NULL,
    Prenoms         VARCHAR(150) NOT NULL,
    Date_naissance  DATE,
    PAY_ID          INT          NOT NULL,
    CONSTRAINT pk_auteur  PRIMARY KEY (AUT_ID),
    CONSTRAINT fk_auteur_pays
        FOREIGN KEY (PAY_ID) REFERENCES PAYS(PAY_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- ------------------------------------------------------------
-- Table LIVRE
-- Un livre appartient à un seul type (1,1 côté Livre).
-- ------------------------------------------------------------
CREATE TABLE LIVRE (
    LIV_ID          INT          NOT NULL AUTO_INCREMENT,
    Titre           VARCHAR(255) NOT NULL,
    Annee_parution  YEAR,
    Resume          TEXT,
    TYP_ID          INT          NOT NULL,
    CONSTRAINT pk_livre PRIMARY KEY (LIV_ID),
    CONSTRAINT fk_livre_type
        FOREIGN KEY (TYP_ID) REFERENCES TYPE_LIVRE(TYP_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- Index pour accélérer les recherches par titre (critère d'optimisation)
CREATE INDEX idx_livre_titre ON LIVRE(Titre);

-- ------------------------------------------------------------
-- Table d'association ECRIRE (Livre ↔ Auteur)
-- Cardinalités (0,n) — (0,n) : un livre peut avoir 0..n auteurs,
-- un auteur peut écrire 0..n livres.
-- Suppression en CASCADE : si un livre ou auteur est supprimé,
-- la liaison disparaît automatiquement.
-- ------------------------------------------------------------
CREATE TABLE ECRIRE (
    LIV_ID  INT NOT NULL,
    AUT_ID  INT NOT NULL,
    CONSTRAINT pk_ecrire PRIMARY KEY (LIV_ID, AUT_ID),
    CONSTRAINT fk_ecrire_livre
        FOREIGN KEY (LIV_ID) REFERENCES LIVRE(LIV_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_ecrire_auteur
        FOREIGN KEY (AUT_ID) REFERENCES AUTEUR(AUT_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- ------------------------------------------------------------
-- Table EDITION
-- ------------------------------------------------------------
CREATE TABLE EDITION (
    EDI_ID  INT         NOT NULL AUTO_INCREMENT,
    Libelle VARCHAR(150) NOT NULL,
    CONSTRAINT pk_edition PRIMARY KEY (EDI_ID)
);

-- ------------------------------------------------------------
-- Table EXEMPLAIRE
-- Chaque exemplaire appartient à un livre (0,n côté Livre)
-- et paraît dans une édition (0,n côté Edition).
-- REFERENCE est la clé naturelle (lettres + chiffres).
-- Si le livre est supprimé → CASCADE (les exemplaires n'ont
-- plus de raison d'exister).
-- ------------------------------------------------------------
CREATE TABLE EXEMPLAIRE (
    REFERENCE   VARCHAR(20) NOT NULL,
    LIV_ID      INT         NOT NULL,
    EDI_ID      INT         NOT NULL,
    CONSTRAINT pk_exemplaire PRIMARY KEY (REFERENCE),
    CONSTRAINT fk_exemplaire_livre
        FOREIGN KEY (LIV_ID) REFERENCES LIVRE(LIV_ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_exemplaire_edition
        FOREIGN KEY (EDI_ID) REFERENCES EDITION(EDI_ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- ------------------------------------------------------------
-- Table INSCRIT
-- L'e-mail doit être unique et respecter un format valide
-- (contrainte CHECK avec une expression régulière).
-- ------------------------------------------------------------
CREATE TABLE INSCRIT (
    NUM_INSCRIT     INT          NOT NULL AUTO_INCREMENT,
    Nom             VARCHAR(100) NOT NULL,
    Prenoms         VARCHAR(150) NOT NULL,
    Adresse         VARCHAR(255),
    Phone           VARCHAR(20),
    Email           VARCHAR(150) NOT NULL,
    score_fidelite  INT          NOT NULL DEFAULT 0,  -- Gestion Gros Lecteurs
    CONSTRAINT pk_inscrit PRIMARY KEY (NUM_INSCRIT),
    -- Unicité de l'e-mail
    CONSTRAINT uq_inscrit_email UNIQUE (Email),
    -- Format e-mail : doit contenir @ et un point après le @
    CONSTRAINT chk_email_format
        CHECK (Email REGEXP '^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$')
);

-- Index pour accélérer les recherches par nom (critère d'optimisation)
CREATE INDEX idx_inscrit_nom ON INSCRIT(Nom);

-- ------------------------------------------------------------
-- Table EMPRUNT
-- Un emprunt concerne un seul exemplaire (1,1 côté Emprunt)
-- et est effectué par un seul inscrit (1,1 côté Emprunt).
-- date_retour NULL = exemplaire non encore rendu.
-- Contrainte : délai ≤ 30 jours.
-- ------------------------------------------------------------
CREATE TABLE EMPRUNT (
    EMP_ID      INT         NOT NULL AUTO_INCREMENT,
    Date_emprunt DATE       NOT NULL,
    Delai       INT         NOT NULL,          -- en nombre de jours
    Date_retour DATE        DEFAULT NULL,      -- NULL = non rendu
    REFERENCE   VARCHAR(20) NOT NULL,
    NUM_INSCRIT INT         NOT NULL,
    CONSTRAINT pk_emprunt PRIMARY KEY (EMP_ID),
    -- Délai maximum de 30 jours
    CONSTRAINT chk_delai_max
        CHECK (Delai > 0 AND Delai <= 30),
    CONSTRAINT fk_emprunt_exemplaire
        FOREIGN KEY (REFERENCE) REFERENCES EXEMPLAIRE(REFERENCE)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_emprunt_inscrit
        FOREIGN KEY (NUM_INSCRIT) REFERENCES INSCRIT(NUM_INSCRIT)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);


-- ============================================================
-- PARTIE 2 : DONNÉES DE TEST (INSERT)
-- ============================================================

-- --- PAYS ---
INSERT INTO PAYS (Libelle) VALUES
    ('Côte d\'Ivoire'),
    ('France'),
    ('États-Unis'),
    ('Sénégal'),
    ('Maroc'),
    ('Royaume-Uni');

-- --- TYPES ---
INSERT INTO TYPE_LIVRE (Libelle) VALUES
    ('Roman'),
    ('Science Fiction'),
    ('Poésie'),
    ('Thriller'),
    ('Histoire'),
    ('Biographie');

-- --- AUTEURS ---
INSERT INTO AUTEUR (Nom, Prenoms, Date_naissance, PAY_ID) VALUES
    ('Kourouma',  'Ahmadou',        '1927-04-24', 1),
    ('Hugo',      'Victor',         '1802-02-26', 2),
    ('Asimov',    'Isaac',          '1920-01-02', 3),
    ('Dick',      'Philip K.',      '1928-12-16', 3),
    ('Clarke',    'Arthur C.',      '1917-12-16', 6),
    ('Diop',      'Birago',         '1906-12-11', 4),
    ('Orwell',    'George',         '1903-06-25', 6),
    ('Senghor',   'Léopold Sédar',  '1906-10-09', 4),
    ('Verne',     'Jules',          '1828-02-08', 2),
    ('Benali',    'Fouad',          '1975-03-15', 5);

-- --- EDITIONS ---
INSERT INTO EDITION (Libelle) VALUES
    ('Gallimard 1ère édition'),
    ('Le Seuil'),
    ('Pocket'),
    ('Folio'),
    ('Présence Africaine'),
    ('HarperCollins'),
    ('Hachette');

-- --- LIVRES ---
INSERT INTO LIVRE (Titre, Annee_parution, Resume, TYP_ID) VALUES
    ('Les Soleils des Indépendances',    1968, 'Roman sur la décolonisation africaine.',          1),
    ('Les Misérables',                   1862, 'Fresque sociale de la France du XIXe siècle.',    1),
    ('Fondation',                        1951, 'L\'Empire Galactique en déclin.',                 2),
    ('Le Cycle de Fondation II',         1952, 'Suite de la saga Fondation.',                    2),
    ('Fondation et Terre',               1986, 'Troisième volet de la Fondation.',               2),
    ('Do Androids Dream of Electric Sheep?', 1968, 'Humanité et androïdes.',                     2),
    ('2001 : L\'Odyssée de l\'Espace',   1968, 'Voyage vers Jupiter et l\'intelligence.',        2),
    ('1984',                             1949, 'Dystopie totalitaire.',                           2),
    ('Le Tour du monde en 80 jours',     1872, 'Aventure et voyage.',                            1),
    ('Contes d\'Amadou Koumba',          1947, 'Contes traditionnels sénégalais.',               3),
    ('Chants d\'Ombre',                  1945, 'Recueil poétique de Senghor.',                   3),
    ('Vingt mille lieues sous les mers', 1870, 'Aventure sous-marine avec le Nautilus.',         1);

-- --- Association ECRIRE (Livre ↔ Auteur) ---
INSERT INTO ECRIRE (LIV_ID, AUT_ID) VALUES
    (1,  1),   -- Kourouma → Les Soleils
    (2,  2),   -- Hugo → Les Misérables
    (3,  3),   -- Asimov → Fondation
    (4,  3),   -- Asimov → Fondation II
    (5,  3),   -- Asimov → Fondation et Terre
    (6,  4),   -- Dick → Do Androids...
    (7,  5),   -- Clarke → 2001
    (8,  7),   -- Orwell → 1984
    (9,  9),   -- Verne → Tour du monde
    (10, 6),   -- Diop → Contes
    (11, 8),   -- Senghor → Chants d'Ombre
    (12, 9);   -- Verne → 20 000 lieues

-- --- EXEMPLAIRES ---
INSERT INTO EXEMPLAIRE (REFERENCE, LIV_ID, EDI_ID) VALUES
    ('EX001A', 1,  5),
    ('EX001B', 1,  5),
    ('EX002A', 2,  4),
    ('EX002B', 2,  4),
    ('EX002C', 2,  4),
    ('EX003A', 3,  6),
    ('EX003B', 3,  6),
    ('EX004A', 4,  6),
    ('EX005A', 5,  6),
    ('EX006A', 6,  3),
    ('EX007A', 7,  3),
    ('EX008A', 8,  4),
    ('EX008B', 8,  4),
    ('EX009A', 9,  7),
    ('EX010A', 10, 5),
    ('EX011A', 11, 5),
    ('EX012A', 12, 7),
    ('EX012B', 12, 7);

-- --- INSCRITS ---
INSERT INTO INSCRIT (Nom, Prenoms, Adresse, Phone, Email, score_fidelite) VALUES
    ('Kouassi',  'Aya',        'Cocody, Abidjan',      '+22507000001', 'aya.kouassi@mail.ci',   5),
    ('Traoré',   'Moussa',     'Plateau, Abidjan',     '+22507000002', 'moussa.traore@mail.ci', 3),
    ('Bah',      'Fatoumata',  'Yopougon, Abidjan',    '+22507000003', 'f.bah@email.com',       8),
    ('Diallo',   'Ibrahima',   'Marcory, Abidjan',     '+22507000004', 'i.diallo@email.com',    2),
    ('N\'Guessan','Konan',     'Adjamé, Abidjan',      '+22507000005', 'k.nguessan@email.com',  0),
    ('Coulibaly','Aminata',    'Treichville, Abidjan', NULL,           'a.coulibaly@email.com', 1),
    ('Sylla',    'Oumar',      'Abobo, Abidjan',       '+22507000007', 'o.sylla@email.com',     4),
    ('Koffi',    'Serge',      'Cocody, Abidjan',      '+22507000008', 's.koffi@email.com',     6);

-- --- EMPRUNTS ---
-- Certains rendus à temps, certains en retard, certains non rendus
INSERT INTO EMPRUNT (Date_emprunt, Delai, Date_retour, REFERENCE, NUM_INSCRIT) VALUES
    -- Rendus à temps
    ('2025-10-01', 14, '2025-10-12', 'EX001A', 1),
    ('2025-10-05', 21, '2025-10-25', 'EX002A', 2),
    ('2025-10-10', 7,  '2025-10-16', 'EX003A', 3),
    -- Rendus en retard
    ('2025-10-01', 7,  '2025-10-15', 'EX008A', 4),  -- retard de 7 jours
    ('2025-11-01', 10, '2025-11-20', 'EX009A', 5),  -- retard de 9 jours
    -- Non rendus et en retard (date_retour NULL)
    ('2025-11-01', 14, NULL, 'EX006A', 1),  -- échéance 15/11 → retard > 10j
    ('2025-11-10', 7,  NULL, 'EX007A', 2),  -- échéance 17/11 → retard > 10j
    ('2025-11-15', 30, NULL, 'EX004A', 3),  -- échéance 15/12 → retard > 10j
    -- Non rendus mais pas encore en retard (test de disponibilité)
    ('2026-03-01', 14, NULL, 'EX001B', 6),
    ('2026-03-05', 10, NULL, 'EX002B', 7);


-- ============================================================
-- PARTIE 3 : REQUÊTES SQL
-- ============================================================

-- ------------------------------------------------------------
-- Requête 1 : Auteurs prolifiques
-- Lister les auteurs ayant rédigé plus de 3 livres de type
-- "Science Fiction", classés par nombre de livres décroissant.
-- ------------------------------------------------------------
SELECT
    A.AUT_ID,
    A.Nom,
    A.Prenoms,
    COUNT(E.LIV_ID) AS nb_sf
FROM AUTEUR A
    JOIN ECRIRE      E  ON A.AUT_ID = E.AUT_ID
    JOIN LIVRE       L  ON E.LIV_ID = L.LIV_ID
    JOIN TYPE_LIVRE  T  ON L.TYP_ID = T.TYP_ID
WHERE T.Libelle = 'Science Fiction'
GROUP BY A.AUT_ID, A.Nom, A.Prenoms
HAVING COUNT(E.LIV_ID) > 3
ORDER BY nb_sf DESC;

-- ------------------------------------------------------------
-- Requête 2 : Taux d'occupation
-- Pour chaque livre, calculer le pourcentage d'exemplaires
-- actuellement empruntés (non rendus) par rapport au stock total.
-- ------------------------------------------------------------
SELECT
    L.LIV_ID,
    L.Titre,
    COUNT(EX.REFERENCE)                                      AS total_exemplaires,
    SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL THEN 1 ELSE 0 END)
                                                             AS nb_empruntes,
    ROUND(
        SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL THEN 1 ELSE 0 END)
        * 100.0 / COUNT(EX.REFERENCE), 2
    )                                                        AS taux_occupation_pct
FROM LIVRE L
    JOIN EXEMPLAIRE EX ON L.LIV_ID = EX.LIV_ID
    LEFT JOIN EMPRUNT EM ON EX.REFERENCE = EM.REFERENCE
                         AND EM.Date_retour IS NULL
GROUP BY L.LIV_ID, L.Titre
ORDER BY taux_occupation_pct DESC;

-- ------------------------------------------------------------
-- Requête 3 : Alerte Retards
-- Lister les inscrits ayant des emprunts non rendus dont la
-- date d'échéance est dépassée de plus de 10 jours.
-- (date d'échéance = Date_emprunt + Delai jours)
-- ------------------------------------------------------------
SELECT DISTINCT
    I.NUM_INSCRIT,
    I.Nom,
    I.Prenoms,
    I.Phone,
    EM.EMP_ID,
    EM.Date_emprunt,
    EM.Delai,
    DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY) AS date_echeance,
    DATEDIFF(CURDATE(), DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY))
                                                      AS jours_de_retard
FROM INSCRIT I
    JOIN EMPRUNT EM ON I.NUM_INSCRIT = EM.NUM_INSCRIT
WHERE EM.Date_retour IS NULL
  AND DATEDIFF(CURDATE(), DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY)) > 10
ORDER BY jours_de_retard DESC;


-- ============================================================
-- PARTIE 4 : PROGRAMMATION AVANCÉE
-- ============================================================

-- Changer le délimiteur pour créer triggers et procédures
DELIMITER $$

-- ------------------------------------------------------------
-- Trigger 1 : tg_verif_dispo
-- AVANT chaque INSERT dans EMPRUNT, vérifier que l'exemplaire
-- n'est pas déjà en cours d'emprunt (non rendu).
-- ------------------------------------------------------------
CREATE TRIGGER tg_verif_dispo
BEFORE INSERT ON EMPRUNT
FOR EACH ROW
BEGIN
    DECLARE nb_emprunts_actifs INT DEFAULT 0;

    -- Compter les emprunts actifs pour cet exemplaire
    SELECT COUNT(*)
    INTO nb_emprunts_actifs
    FROM EMPRUNT
    WHERE REFERENCE   = NEW.REFERENCE
      AND Date_retour IS NULL;

    -- Si au moins un emprunt actif existe → bloquer
    IF nb_emprunts_actifs > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Erreur : cet exemplaire est déjà emprunté et n\'a pas encore été rendu.';
    END IF;
END$$

-- ------------------------------------------------------------
-- Trigger 2 : tg_score_fidelite
-- APRÈS chaque UPDATE sur EMPRUNT (quand Date_retour est renseigné),
-- ajuster le score_fidelite de l'inscrit :
--   +1 si rendu à temps (avant ou à la date d'échéance)
--   -2 si rendu en retard
-- ------------------------------------------------------------
CREATE TRIGGER tg_score_fidelite
AFTER UPDATE ON EMPRUNT
FOR EACH ROW
BEGIN
    -- Déclencher uniquement quand Date_retour passe de NULL à une valeur
    IF OLD.Date_retour IS NULL AND NEW.Date_retour IS NOT NULL THEN

        IF NEW.Date_retour <= DATE_ADD(NEW.Date_emprunt, INTERVAL NEW.Delai DAY) THEN
            -- Rendu à temps → +1 point
            UPDATE INSCRIT
               SET score_fidelite = score_fidelite + 1
             WHERE NUM_INSCRIT = NEW.NUM_INSCRIT;
        ELSE
            -- Rendu en retard → -2 points (le score ne descend pas en dessous de 0)
            UPDATE INSCRIT
               SET score_fidelite = GREATEST(0, score_fidelite - 2)
             WHERE NUM_INSCRIT = NEW.NUM_INSCRIT;
        END IF;

    END IF;
END$$

-- ------------------------------------------------------------
-- Procédure stockée : sp_stats_auteur
-- Prend en paramètre un id_auteur et affiche :
--   1. Nombre total d'ouvrages écrits
--   2. Nombre total d'emprunts générés par ses ouvrages
--   3. Genre (type) le plus fréquent pour cet auteur
-- ------------------------------------------------------------
CREATE PROCEDURE sp_stats_auteur(IN p_aut_id INT)
BEGIN
    DECLARE v_nb_ouvrages   INT          DEFAULT 0;
    DECLARE v_nb_emprunts   INT          DEFAULT 0;
    DECLARE v_genre_frequent VARCHAR(50) DEFAULT 'N/A';
    DECLARE v_auteur_nom    VARCHAR(255) DEFAULT 'Inconnu';

    -- Vérifier que l'auteur existe
    IF NOT EXISTS (SELECT 1 FROM AUTEUR WHERE AUT_ID = p_aut_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Erreur : auteur introuvable avec cet identifiant.';
    END IF;

    -- Nom complet de l'auteur
    SELECT CONCAT(Prenoms, ' ', Nom)
      INTO v_auteur_nom
      FROM AUTEUR
     WHERE AUT_ID = p_aut_id;

    -- 1. Nombre total d'ouvrages écrits
    SELECT COUNT(DISTINCT E.LIV_ID)
      INTO v_nb_ouvrages
      FROM ECRIRE E
     WHERE E.AUT_ID = p_aut_id;

    -- 2. Nombre total d'emprunts générés par ses ouvrages
    SELECT COUNT(DISTINCT EM.EMP_ID)
      INTO v_nb_emprunts
      FROM ECRIRE      E
      JOIN EXEMPLAIRE  EX ON E.LIV_ID  = EX.LIV_ID
      JOIN EMPRUNT     EM ON EX.REFERENCE = EM.REFERENCE
     WHERE E.AUT_ID = p_aut_id;

    -- 3. Genre le plus fréquent
    SELECT T.Libelle
      INTO v_genre_frequent
      FROM ECRIRE      E
      JOIN LIVRE       L  ON E.LIV_ID = L.LIV_ID
      JOIN TYPE_LIVRE  T  ON L.TYP_ID = T.TYP_ID
     WHERE E.AUT_ID = p_aut_id
     GROUP BY T.Libelle
     ORDER BY COUNT(*) DESC
     LIMIT 1;

    -- Affichage du rapport
    SELECT
        v_auteur_nom                            AS Auteur,
        v_nb_ouvrages                           AS `Nombre d'ouvrages`,
        v_nb_emprunts                           AS `Nombre d'emprunts`,
        COALESCE(v_genre_frequent, 'N/A')       AS `Genre le plus fréquent`;
END$$

DELIMITER ;


-- ============================================================
-- PARTIE 5 : INDEX D'OPTIMISATION
-- ============================================================

-- Accélérer les recherches d'emprunts non rendus par exemplaire
CREATE INDEX idx_emprunt_reference   ON EMPRUNT(REFERENCE);

-- Accélérer les jointures sur inscrit dans les emprunts
CREATE INDEX idx_emprunt_inscrit     ON EMPRUNT(NUM_INSCRIT);

-- Accélérer les jointures auteur ↔ pays
CREATE INDEX idx_auteur_pays         ON AUTEUR(PAY_ID);

-- Accélérer les jointures livre ↔ type
CREATE INDEX idx_livre_type          ON LIVRE(TYP_ID);

-- Accélérer les jointures exemplaire ↔ livre
CREATE INDEX idx_exemplaire_livre    ON EXEMPLAIRE(LIV_ID);


-- ============================================================
-- TESTS DE VALIDATION
-- ============================================================

-- Test du trigger tg_verif_dispo (doit lever une erreur)
-- L'exemplaire EX001B est déjà emprunté (emprunt non rendu)
-- INSERT INTO EMPRUNT (Date_emprunt, Delai, REFERENCE, NUM_INSCRIT)
-- VALUES (CURDATE(), 7, 'EX001B', 4);

-- Test de la procédure sp_stats_auteur pour Isaac Asimov (AUT_ID = 3)
CALL sp_stats_auteur(3);

-- Vérification des 3 requêtes principales
SELECT '=== Requête 1 : Auteurs prolifiques ===' AS info;
SELECT A.Nom, A.Prenoms, COUNT(E.LIV_ID) AS nb_sf
FROM AUTEUR A
    JOIN ECRIRE E ON A.AUT_ID = E.AUT_ID
    JOIN LIVRE L ON E.LIV_ID = L.LIV_ID
    JOIN TYPE_LIVRE T ON L.TYP_ID = T.TYP_ID
WHERE T.Libelle = 'Science Fiction'
GROUP BY A.AUT_ID, A.Nom, A.Prenoms
HAVING COUNT(E.LIV_ID) > 3
ORDER BY nb_sf DESC;

SELECT '=== Requête 2 : Taux d occupation ===' AS info;
SELECT L.Titre,
       COUNT(EX.REFERENCE) AS total,
       SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL THEN 1 ELSE 0 END) AS empruntes,
       ROUND(SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(EX.REFERENCE), 2) AS taux_pct
FROM LIVRE L
    JOIN EXEMPLAIRE EX ON L.LIV_ID = EX.LIV_ID
    LEFT JOIN EMPRUNT EM ON EX.REFERENCE = EM.REFERENCE AND EM.Date_retour IS NULL
GROUP BY L.LIV_ID, L.Titre
ORDER BY taux_pct DESC;

SELECT '=== Requête 3 : Alerte Retards ===' AS info;
SELECT I.Nom, I.Prenoms, I.Phone,
       DATEDIFF(CURDATE(), DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY)) AS jours_retard
FROM INSCRIT I
    JOIN EMPRUNT EM ON I.NUM_INSCRIT = EM.NUM_INSCRIT
WHERE EM.Date_retour IS NULL
  AND DATEDIFF(CURDATE(), DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY)) > 10
ORDER BY jours_retard DESC;

-- ============================================================
-- FIN DU SCRIPT
-- ============================================================
