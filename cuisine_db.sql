-- ============================================================
--  CuisineDB — Base de données de gestion de recettes
--  SGBD : PostgreSQL
-- ============================================================


-- ============================================================
--  1. SUPPRESSION (pour repartir propre si besoin)
-- ============================================================
DROP TABLE IF EXISTS recette_tag        CASCADE;
DROP TABLE IF EXISTS etape              CASCADE;
DROP TABLE IF EXISTS recette_ingredient CASCADE;
DROP TABLE IF EXISTS avis               CASCADE;
DROP TABLE IF EXISTS recette            CASCADE;
DROP TABLE IF EXISTS ingredient         CASCADE;
DROP TABLE IF EXISTS categorie          CASCADE;
DROP TABLE IF EXISTS tag                CASCADE;
DROP TABLE IF EXISTS utilisateur        CASCADE;
DROP TABLE IF EXISTS unite              CASCADE;
DROP TABLE IF EXISTS historique_commande CASCADE;
DROP TABLE IF EXISTS historique_stock   CASCADE;
DROP TABLE IF EXISTS planning_menu      CASCADE;
DROP TABLE IF EXISTS commande_menu      CASCADE;
DROP TABLE IF EXISTS commande           CASCADE;
DROP TABLE IF EXISTS menu_recette       CASCADE;
DROP TABLE IF EXISTS menu               CASCADE;
DROP TABLE IF EXISTS fournisseur_ingredient CASCADE;
DROP TABLE IF EXISTS fournisseur        CASCADE;
DROP TABLE IF EXISTS stock              CASCADE;
DROP TABLE IF EXISTS role               CASCADE;


-- ============================================================
--  2. CRÉATION DES TABLES
-- ============================================================

CREATE TABLE role (
    id SERIAL PRIMARY KEY,
    libelle VARCHAR(50) UNIQUE NOT NULL,
    description TEXT
);

CREATE TABLE utilisateur (
    id          SERIAL PRIMARY KEY,
    nom         VARCHAR(100) NOT NULL,
    email       VARCHAR(150) UNIQUE NOT NULL,
    mot_de_passe TEXT NOT NULL,
    id_role     INTEGER REFERENCES role(id),
    created_at  TIMESTAMP DEFAULT NOW()
);

CREATE TABLE categorie (
    id   SERIAL PRIMARY KEY,
    nom  VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE tag (
    id   SERIAL PRIMARY KEY,
    nom  VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE unite (
    id           SERIAL PRIMARY KEY,
    nom          VARCHAR(50)  NOT NULL,
    abreviation  VARCHAR(10)  NOT NULL
);

CREATE TABLE ingredient (
    id   SERIAL PRIMARY KEY,
    nom  VARCHAR(150) UNIQUE NOT NULL
);

CREATE TABLE recette (
    id              SERIAL PRIMARY KEY,
    titre           VARCHAR(200) NOT NULL,
    description     TEXT,
    temps_prep      INTEGER CHECK (temps_prep >= 0),
    temps_cuisson   INTEGER CHECK (temps_cuisson >= 0),
    nb_portions     INTEGER CHECK (nb_portions > 0),
    difficulte      VARCHAR(20) CHECK (difficulte IN ('Facile','Moyen','Difficile')),
    calories        INTEGER CHECK (calories >= 0),
    proteines       NUMERIC(6,2),
    glucides        NUMERIC(6,2),
    lipides         NUMERIC(6,2),
    cout_production NUMERIC(10,2) DEFAULT 0,
    id_categorie    INTEGER REFERENCES categorie(id) ON DELETE SET NULL,
    id_utilisateur  INTEGER REFERENCES utilisateur(id) ON DELETE CASCADE,
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE recette_ingredient (
    id              SERIAL PRIMARY KEY,
    id_recette      INTEGER NOT NULL REFERENCES recette(id) ON DELETE CASCADE,
    id_ingredient   INTEGER NOT NULL REFERENCES ingredient(id) ON DELETE RESTRICT,
    id_unite        INTEGER REFERENCES unite(id) ON DELETE SET NULL,
    quantite        NUMERIC(8,2) NOT NULL CHECK (quantite > 0),
    UNIQUE (id_recette, id_ingredient)
);

CREATE TABLE etape (
    id          SERIAL PRIMARY KEY,
    id_recette  INTEGER NOT NULL REFERENCES recette(id) ON DELETE CASCADE,
    numero      INTEGER NOT NULL CHECK (numero > 0),
    description TEXT NOT NULL,
    UNIQUE (id_recette, numero)
);

CREATE TABLE recette_tag (
    id_recette  INTEGER NOT NULL REFERENCES recette(id) ON DELETE CASCADE,
    id_tag      INTEGER NOT NULL REFERENCES tag(id) ON DELETE CASCADE,
    PRIMARY KEY (id_recette, id_tag)
);

CREATE TABLE avis (
    id              SERIAL PRIMARY KEY,
    id_recette      INTEGER NOT NULL REFERENCES recette(id) ON DELETE CASCADE,
    id_utilisateur  INTEGER NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
    note            INTEGER CHECK (note BETWEEN 1 AND 5),
    commentaire     TEXT,
    created_at      TIMESTAMP DEFAULT NOW(),
    UNIQUE (id_recette, id_utilisateur)
);

CREATE TABLE stock (
    id SERIAL PRIMARY KEY,
    id_ingredient INTEGER UNIQUE REFERENCES ingredient(id),
    quantite_disponible NUMERIC(10,2) DEFAULT 0 CHECK (quantite_disponible >= 0),
    seuil_minimum NUMERIC(10,2) DEFAULT 0 CHECK (seuil_minimum >= 0),
    date_maj TIMESTAMP DEFAULT NOW()
);

CREATE TABLE fournisseur (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(150) NOT NULL,
    email VARCHAR(150),
    telephone VARCHAR(20),
    adresse TEXT,
    actif BOOLEAN DEFAULT TRUE
);

CREATE TABLE fournisseur_ingredient (
    id_fournisseur INTEGER REFERENCES fournisseur(id) ON DELETE CASCADE,
    id_ingredient INTEGER REFERENCES ingredient(id) ON DELETE CASCADE,
    prix NUMERIC(10,2) CHECK (prix >= 0),
    delai_livraison INTEGER,
    PRIMARY KEY (id_fournisseur, id_ingredient)
);

CREATE TABLE menu (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(200) NOT NULL,
    prix_vente NUMERIC(10,2) CHECK (prix_vente >= 0),
    cout_total NUMERIC(10,2) DEFAULT 0,
    marge NUMERIC(10,2) DEFAULT 0,
    disponible BOOLEAN DEFAULT TRUE,
    id_utilisateur INTEGER REFERENCES utilisateur(id)
);

CREATE TABLE menu_recette (
    id_menu INTEGER REFERENCES menu(id) ON DELETE CASCADE,
    id_recette INTEGER REFERENCES recette(id) ON DELETE CASCADE,
    PRIMARY KEY (id_menu, id_recette)
);

CREATE TABLE commande (
    id SERIAL PRIMARY KEY,
    id_client INTEGER REFERENCES utilisateur(id),
    date_commande TIMESTAMP DEFAULT NOW(),
    statut VARCHAR(20) DEFAULT 'En attente' CHECK (statut IN ('En attente','En cours','Livrée','Annulée')),
    montant_total NUMERIC(10,2) DEFAULT 0,
    notes TEXT
);

CREATE TABLE commande_menu (
    id_commande INTEGER REFERENCES commande(id) ON DELETE CASCADE,
    id_menu INTEGER REFERENCES menu(id) ON DELETE RESTRICT,
    quantite INTEGER DEFAULT 1 CHECK (quantite > 0),
    prix_unitaire NUMERIC(10,2),
    PRIMARY KEY (id_commande, id_menu)
);

CREATE TABLE planning_menu (
    id SERIAL PRIMARY KEY,
    date_planifiee DATE NOT NULL,
    type_repas VARCHAR(20) CHECK (type_repas IN ('Petit-déjeuner','Déjeuner','Dîner')),
    id_menu INTEGER REFERENCES menu(id),
    id_utilisateur INTEGER REFERENCES utilisateur(id)
);

CREATE TABLE historique_stock (
    id SERIAL PRIMARY KEY,
    id_ingredient INTEGER REFERENCES ingredient(id),
    type_mouvement VARCHAR(10) CHECK (type_mouvement IN ('entree','sortie')),
    quantite NUMERIC(10,2) NOT NULL,
    id_utilisateur INTEGER REFERENCES utilisateur(id),
    date_mouvement TIMESTAMP DEFAULT NOW(),
    motif TEXT 
);

CREATE TABLE historique_commande (
    id SERIAL PRIMARY KEY,
    id_commande INTEGER REFERENCES commande(id),
    ancien_statut VARCHAR(20),
    nouveau_statut VARCHAR(20),
    date_changement TIMESTAMP DEFAULT NOW()
);


-- ============================================================
--  LE TRIGGER (MISE À JOUR AUTOMATIQUE DU STOCK)
-- ============================================================
CREATE OR REPLACE FUNCTION diminuer_stock_commande()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE stock 
    SET quantite_disponible = quantite_disponible - (ri.quantite * NEW.quantite)
    FROM recette_ingredient ri
    JOIN menu_recette mr ON ri.id_recette = mr.id_recette
    WHERE mr.id_menu = NEW.id_menu 
    AND stock.id_ingredient = ri.id_ingredient;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_maj_stock_commande
AFTER INSERT ON commande_menu
FOR EACH ROW EXECUTE FUNCTION diminuer_stock_commande();


-- ============================================================
--  3. INSERTIONS — Données de test
-- ============================================================

-- Utilisateurs
INSERT INTO utilisateur (nom, email, mot_de_passe) VALUES
('Alice Dupont',  'alice@example.com',  'hash_alice'),
('Marc Bernard',  'marc@example.com',   'hash_marc');

-- Catégories
INSERT INTO categorie (nom) VALUES
('Entrée'),
('Plat principal'),
('Dessert'),
('Soupe'),
('Boisson'),
('Apéritif');

-- Tags
INSERT INTO tag (nom) VALUES
('végétarien'),
('rapide'),
('français'),
('sans gluten'),
('hivernal'),
('mijoté');

-- Unités
INSERT INTO unite (nom, abreviation) VALUES
('kilogramme',       'kg'),
('gramme',           'g'),
('centilitre',       'cl'),
('litre',            'L'),
('cuillère à soupe', 'cs'),
('cuillère à café',  'cc'),
('pièce',            'pcs');

-- Ingrédients
INSERT INTO ingredient (nom) VALUES
('Bœuf à braiser'),
('Vin rouge'),
('Lardons'),
('Champignons de Paris'),
('Carottes'),
('Oignons'),
('Ail'),
('Bouquet garni'),
('Pommes'),
('Beurre'),
('Sucre'),
('Pâte feuilletée'),
('Courgettes'),
('Aubergines'),
('Poivrons'),
('Tomates'),
('Huile d''olive'),
('Bouillon de bœuf'),
('Gruyère râpé'),
('Pain de campagne');

-- Recettes
INSERT INTO recette (titre, description, temps_prep, temps_cuisson, nb_portions, difficulte, calories, proteines, glucides, lipides, id_categorie, id_utilisateur) VALUES
('Bœuf Bourguignon',
 'Un grand classique de la cuisine française mijotée au vin rouge.',
 30, 180, 6, 'Moyen', 520, 42.0, 15.0, 28.0, 2, 1),

('Tarte Tatin',
 'Tarte aux pommes caramélisées renversée, servie tiède.',
 20, 45, 8, 'Facile', 280, 3.0, 42.0, 12.0, 3, 1),

('Ratatouille Provençale',
 'Légumes du soleil mijotés à l''huile d''olive.',
 25, 60, 4, 'Facile', 180, 5.0, 22.0, 9.0, 2, 2),

('Soupe à l''Oignon',
 'Soupe gratinée traditionnelle au gruyère fondu.',
 15, 45, 4, 'Facile', 310, 14.0, 38.0, 11.0, 4, 2);

-- Ingrédients des recettes
-- Bœuf Bourguignon (id=1)
INSERT INTO recette_ingredient (id_recette, id_ingredient, id_unite, quantite) VALUES
(1,  1, 1, 1.2),   -- 1.2 kg bœuf
(1,  2, 3, 75),    -- 75 cl vin rouge
(1,  3, 2, 200),   -- 200 g lardons
(1,  4, 2, 300),   -- 300 g champignons
(1,  5, 7, 3),     -- 3 pcs carottes
(1,  6, 7, 2),     -- 2 pcs oignons
(1,  8, 7, 1);     -- 1 bouquet garni

-- Tarte Tatin (id=2)
INSERT INTO recette_ingredient (id_recette, id_ingredient, id_unite, quantite) VALUES
(2,  9, 7, 6),     -- 6 pcs pommes
(2, 10, 2, 80),    -- 80 g beurre
(2, 11, 2, 120),   -- 120 g sucre
(2, 12, 7, 1);     -- 1 pâte feuilletée

-- Ratatouille (id=3)
INSERT INTO recette_ingredient (id_recette, id_ingredient, id_unite, quantite) VALUES
(3, 13, 7, 3),     -- 3 pcs courgettes
(3, 14, 7, 2),     -- 2 pcs aubergines
(3, 15, 7, 2),     -- 2 pcs poivrons
(3, 16, 7, 4),     -- 4 pcs tomates
(3, 17, 5, 4);     -- 4 cs huile d'olive

-- Soupe à l'Oignon (id=4)
INSERT INTO recette_ingredient (id_recette, id_ingredient, id_unite, quantite) VALUES
(4,  6, 7, 6),     -- 6 pcs oignons
(4, 18, 4, 1.5),   -- 1.5 L bouillon
(4, 19, 2, 150),   -- 150 g gruyère
(4, 20, 7, 4),     -- 4 pcs pain
(4, 10, 2, 40);    -- 40 g beurre

-- Étapes de préparation
-- Bœuf Bourguignon
INSERT INTO etape (id_recette, numero, description) VALUES
(1, 1, 'Couper le bœuf en gros cubes, saler et poivrer.'),
(1, 2, 'Faire dorer les morceaux dans de l''huile bien chaude.'),
(1, 3, 'Faire revenir les lardons, oignons et carottes.'),
(1, 4, 'Déglacer au vin rouge et ajouter le bouquet garni.'),
(1, 5, 'Couvrir et laisser mijoter 3h à feu très doux.');

-- Tarte Tatin
INSERT INTO etape (id_recette, numero, description) VALUES
(2, 1, 'Éplucher et couper les pommes en quartiers.'),
(2, 2, 'Faire fondre le beurre avec le sucre jusqu''au caramel doré.'),
(2, 3, 'Disposer les pommes serrées sur le caramel.'),
(2, 4, 'Couvrir de pâte feuilletée et rentrer les bords.'),
(2, 5, 'Cuire 40 min à 180°C puis retourner immédiatement.');

-- Ratatouille
INSERT INTO etape (id_recette, numero, description) VALUES
(3, 1, 'Couper tous les légumes en rondelles fines.'),
(3, 2, 'Faire revenir l''oignon et l''ail dans l''huile d''olive.'),
(3, 3, 'Ajouter les légumes par couches en alternant.'),
(3, 4, 'Assaisonner, couvrir et mijoter 45 min à feu doux.');

-- Soupe à l'Oignon
INSERT INTO etape (id_recette, numero, description) VALUES
(4, 1, 'Émincer finement les oignons.'),
(4, 2, 'Les caraméliser 30 min dans le beurre à feu doux.'),
(4, 3, 'Ajouter le bouillon et laisser mijoter 15 min.'),
(4, 4, 'Verser dans des bols, déposer le pain et le gruyère.'),
(4, 5, 'Gratiner 10 min au four à 220°C.');

-- Tags des recettes
INSERT INTO recette_tag (id_recette, id_tag) VALUES
(1, 3), (1, 5), (1, 6),   -- Bœuf : français, hivernal, mijoté
(2, 3), (2, 2),            -- Tatin : français, rapide
(3, 1), (3, 4),            -- Ratatouille : végétarien, sans gluten
(4, 3), (4, 5);            -- Soupe : français, hivernal

-- Avis
INSERT INTO avis (id_recette, id_utilisateur, note, commentaire) VALUES
(1, 2, 5, 'Excellent ! La viande est fondante, parfait pour l''hiver.'),
(2, 2, 4, 'Très bonne tarte, le caramel est parfait.'),
(3, 1, 5, 'Léger et savoureux, je refais cette recette souvent.'),
(4, 1, 4, 'Réconfortant et généreux, parfait par temps froid.');

--commande
INSERT INTO commande (id_client, date_commande, statut, montant_total, notes) VALUES
(1, '2026-03-21 00:45:04', 'En attente', 12000, 'pizza au fromage'),
(2, '2026-03-21 00:45:04', 'En cours', 4000, 'Anonyme'),
(1, '2026-03-21 00:45:04', 'Livrée', 15000, 'Livraison demandée');


INSERT INTO stock (id_ingredient, quantite_disponible, seuil_minimum) VALUES 
(1, 1000.0, 10.0), -- 1000 kg de Bœuf
(2, 500.0, 5.0),   -- 500 L de Vin
(3, 500.0, 5.0);   -- 500 g/kg de Lardons


INSERT INTO fournisseur (nom, email) VALUES ('Fournisseur A', 'a@test.com');

INSERT INTO fournisseur_ingredient (id_fournisseur, id_ingredient, prix) VALUES (1, 1, 12.50);

INSERT INTO menu (nom, prix_vente, cout_total, marge, id_utilisateur) VALUES ('Menu Classique', 25.0, 15.0, 10.0, 1);

INSERT INTO menu_recette (id_menu, id_recette) VALUES (1, 1);

INSERT INTO commande (id_client, statut, montant_total, notes) VALUES (2, 'En attente', 25.0, 'Pizza');

INSERT INTO commande_menu (id_commande, id_menu, quantite, prix_unitaire) 
VALUES (1, 1, 1, 25.0);

INSERT INTO planning_menu (date_planifiee, type_repas, id_menu, id_utilisateur) 
VALUES (CURRENT_DATE, 'Déjeuner', 1, 1);

INSERT INTO historique_stock (id_ingredient, type_mouvement, quantite, motif, id_utilisateur) 
VALUES (1, 'sortie', 1.2, 'Cuisine', 1);


INSERT INTO historique_commande (id_commande, nouveau_statut) 
VALUES (1, 'En cours');



-- ============================================================
--  4. REQUÊTES UTILES
-- ============================================================

-- R1 : Toutes les recettes avec leur catégorie
SELECT r.id, r.titre, c.nom AS categorie, r.difficulte,
       r.temps_prep + r.temps_cuisson AS temps_total_min,
       r.nb_portions
FROM recette r
JOIN categorie c ON r.id_categorie = c.id
ORDER BY r.titre;

-- R2 : Ingrédients d'une recette (ex: Bœuf Bourguignon)
SELECT i.nom AS ingredient, ri.quantite, u.abreviation AS unite
FROM recette_ingredient ri
JOIN ingredient i ON ri.id_ingredient = i.id
JOIN unite      u ON ri.id_unite = u.id
WHERE ri.id_recette = 1
ORDER BY i.nom;

-- R3 : Étapes d'une recette dans l'ordre
SELECT numero, description
FROM etape
WHERE id_recette = 1
ORDER BY numero;

-- R4 : Note moyenne par recette
SELECT r.titre, ROUND(AVG(a.note), 1) AS note_moyenne, COUNT(a.id) AS nb_avis
FROM recette r
LEFT JOIN avis a ON r.id = a.id_recette
GROUP BY r.id, r.titre
ORDER BY note_moyenne DESC NULLS LAST;

-- R5 : Recettes végétariennes
SELECT r.titre, c.nom AS categorie
FROM recette r
JOIN categorie c ON r.id_categorie = c.id
JOIN recette_tag rt ON r.id = rt.id_recette
JOIN tag t ON rt.id_tag = t.id
WHERE t.nom = 'végétarien';

-- R6 : Recettes avec leur liste de tags
SELECT r.titre, STRING_AGG(t.nom, ', ') AS tags
FROM recette r
JOIN recette_tag rt ON r.id = rt.id_recette
JOIN tag t ON rt.id_tag = t.id
GROUP BY r.id, r.titre
ORDER BY r.titre;

-- R7 : Recettes les moins caloriques (par portion)
SELECT titre, calories, nb_portions,
       ROUND(calories::NUMERIC / NULLIF(nb_portions, 0), 0) AS cal_par_portion
FROM recette
WHERE calories IS NOT NULL
ORDER BY cal_par_portion ASC;


-- R8 : Recettes créées par un utilisateur
SELECT r.titre, r.created_at
FROM recette r
JOIN utilisateur u ON r.id_utilisateur = u.id
WHERE u.email = 'alice@example.com'
ORDER BY r.created_at DESC;

-- R9 : Ingrédients utilisés dans plus d'une recette
SELECT i.nom, COUNT(DISTINCT ri.id_recette) AS nb_recettes
FROM ingredient i
JOIN recette_ingredient ri ON i.id = ri.id_ingredient
GROUP BY i.nom
HAVING COUNT(DISTINCT ri.id_recette) > 1
ORDER BY nb_recettes DESC;

-- R10 : Fiche complète d'une recette (tout en une requête)
SELECT
    r.titre,
    c.nom                                       AS categorie,
    r.difficulte,
    r.temps_prep                                AS prep_min,
    r.temps_cuisson                             AS cuisson_min,
    r.nb_portions,
    r.calories,
    STRING_AGG(DISTINCT t.nom, ', ')            AS tags,
    ROUND(AVG(a.note), 1)                       AS note_moyenne
FROM recette r
LEFT JOIN categorie    c  ON r.id_categorie = c.id
LEFT JOIN recette_tag  rt ON r.id = rt.id_recette
LEFT JOIN tag          t  ON rt.id_tag = t.id
LEFT JOIN avis         a  ON r.id = a.id_recette
WHERE r.id = 1
GROUP BY r.id, c.nom;

-- R1.Liste des recettes avec coût de production

SELECT r.titre, c.nom AS categorie, r.difficulte,
r.temps_prep + r.temps_cuisson AS temps_total,
r.cout_production,
u.nom AS cuisinier
FROM recette r
JOIN categorie c ON r.id_categorie = c.id
JOIN utilisateur u ON r.id_utilisateur = u.id
ORDER BY r.cout_production ASC;


 --- R11.Stock faible (ingrédients sous le seuil minimum)


SELECT i.nom AS ingredient, s.quantite_disponible, s.seuil_minimum
FROM stock s
JOIN ingredient i ON s.id_ingredient = i.id
WHERE s.quantite_disponible < s.seuil_minimum
ORDER BY (s.quantite_disponible - s.seuil_minimum) ASC;


 --- R12.Menus avec marge bénéficiaire

SELECT m.nom, m.prix_vente, m.cout_total, m.marge,
ROUND(m.marge / NULLIF(m.prix_vente, 0) * 100, 1) AS pct_marge
FROM menu m
WHERE m.disponible = TRUE
ORDER BY pct_marge DESC;

 --- R13.Commandes par statut

SELECT c.statut, COUNT(*) AS nb_commandes,
SUM(c.montant_total) AS chiffre_affaires
FROM commande c
GROUP BY c.statut
ORDER BY nb_commandes DESC;


 --- R14.Recettes réalisables avec le stock actuel

SELECT r.titre, r.cout_production
FROM recette r 
WHERE NOT EXISTS (
    SELECT 1 FROM recette_ingredient ri
    JOIN stock s ON ri.id_ingredient = s.id_ingredient
    WHERE ri.id_recette = r.id
    AND s.quantite_disponible < ri.quantite
)
ORDER BY r.titre;



--- R15.Historique des mouvements de stock sur 30 jours

SELECT i.nom AS ingredient, hs.type_mouvement,
hs.quantite, hs.date_mouvement,
hs.motif, u.nom AS utilisateur
FROM historique_stock hs
JOIN ingredient i ON hs.id_ingredient = i.id
JOIN utilisateur u ON hs.id_utilisateur = u.id
WHERE hs.date_mouvement >= NOW() - INTERVAL '30 days'
ORDER BY hs.date_mouvement DESC;


--- R16.Planning hebdomadaire

SELECT pm.date_planifiee, pm.type_repas,
m.nom AS menu, m.prix_vente
FROM planning_menu pm
JOIN menu m ON pm.id_menu = m.id
WHERE pm.date_planifiee BETWEEN CURRENT_DATE
AND CURRENT_DATE + INTERVAL '7 days'
ORDER BY pm.date_planifiee, pm.type_repas;


--- R17.Top 5 ingrédients les plus consommés

SELECT i.nom, SUM(hs.quantite) AS total_consomme
FROM historique_stock hs
JOIN ingredient i ON hs.id_ingredient = i.id
WHERE hs.type_mouvement = 'sortie'
GROUP BY i.nom
ORDER BY total_consomme DESC
LIMIT 5;

