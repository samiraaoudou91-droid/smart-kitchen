# smart-kitchen
#  CuisineDB — Système Expert de Gestion de Production Culinaire

##  Sommaire
* [Vision du Projet](#-vision-du-projet)
* [Architecture de la Base de Données](#-architecture-de-la-base-de-données)
* [Fonctionnalités Avancées & Logique Métier](#-fonctionnalités-avancées--logique-métier)
* [Sécurité & Intégrité des Données](#-sécurité--intégrité-des-données)
* [Installation & Utilisation](#-installation--utilisation)
* [Perspectives d'Évolution](#-perspectives-dévolution)

---

##  Vision du Projet
**CuisineDB** n'est pas une simple liste de recettes. C'est un moteur de gestion **Data-Driven** conçu pour résoudre les problématiques réelles d'un établissement de restauration :

* **Le gaspillage :** Suivi ultra-précis des stocks.
* **La rentabilité :** Calcul automatisé des marges et coûts de production.
* **L'automatisation :** Réduction des erreurs humaines via des triggers intelligents.

Ce projet démontre une maîtrise de la modélisation relationnelle et du langage **PL/pgSQL**.

---

## 🏗️ Architecture de la Base de Données
Le schéma est normalisé en **3NF (Troisième Forme Normale)** pour éviter toute redondance et assurer une cohérence maximale.

### 🧩 Les 3 Pôles Majeurs :
1.  **Pôle Production (Le Catalogue) :** Tables `recette`, `ingredient`, `categorie`, `tag` et `etape`. Il gère le savoir-faire.
2.  **Pôle Logistique (Le Stock) :** Tables `stock`, `fournisseur` et `historique_stock`. Il gère les flux entrants et sortants.
3.  **Pôle Ventes (Le Business) :** Tables `menu`, `commande`, `commande_menu` et `planning_menu`. Il gère l'aspect financier et opérationnel.

---

##  Fonctionnalités Avancées & Logique Métier

### Le Trigger "Auto-Stock"
L'innovation majeure réside dans le trigger `diminuer_stock_commande()`.

* **Mécanisme :** À chaque insertion dans `commande_menu`, le système parcourt récursivement les ingrédients des recettes liées au menu commandé et met à jour les quantités disponibles en temps réel.
* **Avantage :** L'inventaire est toujours à jour sans aucune saisie manuelle supplémentaire.

###  Intelligence Analytique (Requêtes SQL)
Le projet inclut une suite de scripts SQL pour le pilotage :
* **Analyse de Rentabilité (R12) :** Calcule le pourcentage de marge brute par menu.
* **Faisabilité en Temps Réel (R14) :** Identifie quelles recettes peuvent être cuisinées immédiatement en fonction des stocks restants.
* **Alerte Approvisionnement (R11) :** Liste prioritaire des ingrédients ayant franchi le seuil critique (`seuil_minimum`).

---

## Sécurité & Intégrité des Données
La base est protégée par des mécanismes natifs **PostgreSQL** :

* **Contraintes de Domaine :** Utilisation de `CHECK` pour interdire les prix négatifs ou les temps de cuisson incohérents.
* **Intégrité de Stock :** La contrainte `quantite_disponible >= 0` couplée au trigger garantit qu'une commande ne peut pas être validée si les ingrédients sont insuffisants.
* **Gestion des Clés :** Utilisation rigoureuse de `ON DELETE CASCADE` et `SET NULL` pour maintenir la cohérence lors de la suppression d'utilisateurs ou de catégories.

---

## Installation & Utilisation
### Prérequis
* PostgreSQL 14+
* Un client SQL (pgAdmin, DBeaver ou psql)

### Déploiement
1.  Clonez le dépôt.
2.  Créez la base de données :
 CREATE DATABASE cuisinedb`
3.  Importez le schéma :
 `psql -d cuisinedb -f script.sql`


##  Perspectives d'Évolution
Ce backend est conçu pour être **"API-Ready"**. Les prochaines étapes incluent :

* **Intégration Backend :** Développement d'une API REST avec **Node.js/Express**.
* **Module IA :** Utilisation de **TensorFlow** pour prédire les besoins en stock selon l'historique des commandes.
* **Interface Holographique :** Couplage avec le projet **HoloGlam** pour une visualisation des recettes en 3D.

## Auteur
SAMIRA AOUDOU, Entrepreneure passionnée par le Backend & l'Innovation.
