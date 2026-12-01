-- KARASUP : audit et migration préparatoire (NE PAS EXECUTER sans revue)
-- Les commandes clients contiennent des données personnelles.
-- Le stockage actuel du site utilise localStorage pour orders, tracking, drivers,
-- approvals, shops et collections imbriquées. Une migration cloud nécessite des
-- politiques distinctes pour les clients anonymes et l'administrateur.
--
-- La politique existante "Admin write catalog" est une politique FOR ALL limitée
-- à l'UID admin; elle ne rend pas les collections autres que catalog accessibles
-- aux clients anonymes. Le site doit donc être adapté avant migration.
--
-- Plan sécurisé recommandé:
-- 1. Définir une table de commandes avec identifiant opaque et code de suivi.
-- 2. Créer une RPC SECURITY DEFINER pour déposer une commande validée,
--    en limitant les champs, tailles et fréquences, sans autoriser SELECT public.
-- 3. Créer une RPC de consultation de suivi qui retourne uniquement les champs
--    publics d'une commande, à partir d'un code aléatoire suffisamment long.
-- 4. Restreindre la gestion de commandes, livreurs et affectations à l'UID admin.
-- 5. Ne jamais exposer coordonnées GPS, téléphone, notes et adresse via
--    publication Realtime ou SELECT anon.
-- 6. Migrer les commandes localStorage après validation et prévoir sauvegarde.
--
-- Ce fichier est une note de conception, volontairement sans commandes SQL
-- exécutables, car les règles et RPC doivent être adaptées et testées ensemble.


## Checklist avant migration

- [ ] Confirmer que les commandes client ne sont pas lisibles par un rôle public (anon).
- [ ] Concevoir une RPC de création de commande avec validation des champs et limitation anti-abus.
- [ ] Concevoir une RPC de suivi par code opaque, qui ne renvoie ni téléphone, ni adresse, ni GPS, ni note.
- [ ] Restreindre les lectures et modifications administratives par UID authentifié.
- [ ] Revoir l'authentification et les permissions livreurs avant de synchroniser leurs courses.
- [ ] Tester avec deux appareils et trois rôles distincts (client anonyme, admin, livreur).
- [ ] Sauvegarder les données locales et définir une procédure de retour arrière.
- [ ] Migrer uniquement après validation des politiques RLS et des fonctions SQL.

## État actuel

Cette migration n'est pas réalisée. Les commandes, le suivi et les données livreurs ne sont pas partagés par Supabase dans la version actuelle du code. Ne pas annoncer la gestion cloud multi-appareils comme opérationnelle tant que la migration et les tests ne sont pas terminés.


## Plan technique détaillé (migration en étapes)

### A. Modèle de données envisagé
- `karasup_orders_private`: données complètes de commande (client, adresse, téléphone, articles, paiement, statut, historique, GPS); accès réservé à l'administrateur.
- `karasup_tracking_public`: projection minimale et séparée pour le suivi public (code opaque, statut, mode, dates, nom de livreur seulement si nécessaire). Ne pas copier les coordonnées, adresse, téléphone ou notes.
- `karasup_driver_jobs`: affectations des livreurs, accessible uniquement au compte livreur autorisé et à l'administrateur.
- `karasup_data`: continuer à l'utiliser pour catalogue et données administratives non sensibles; examiner chaque collection avant de l'y ajouter.

### B. Étapes de réalisation
1. Créer les tables et fonctions SQL, avec RLS stricte, sans exposer la table privée par SELECT public.
2. Ajouter dans le code une couche de stockage cloud dédiée et testable, sans changer le comportement de la boutique en une seule fois.
3. Migrer d'abord les commandes nouvelles, puis le suivi et les affectations livreurs.
4. Prévoir une migration contrôlée des données locales existantes, sans suppression automatique du navigateur.
5. Tester les parcours: commande, suivi par code, changement de statut, affectation et livraison terminée, sur plusieurs appareils.
6. Garder un retour arrière vers la version précédente en cas d'échec.

### C. Tests de sécurité obligatoires
- Un visiteur anonyme ne peut ni lire la table privée des commandes, ni accéder à des commandes par identifiant deviné.
- Le suivi public n'affiche que les données expressément autorisées.
- Un compte non-admin ne peut pas modifier les commandes, les produits ou les affectations.
- Un livreur ne peut consulter que ses propres affectations.
- Le site n'utilise jamais une clé Supabase secrète dans le navigateur.
- Les erreurs de synchronisation sont visibles et les modifications ne sont pas annoncées comme enregistrées tant qu'elles ne le sont pas.

**Aucun changement de fonctionnement n'est appliqué au site par cette note.** Les scripts SQL et modifications de code seront livrés ensemble après revue des règles de confidentialité.


## Point de vigilance supplémentaire : codes de suivi

Le code actuellement généré par le site est de 5 caractères après le préfixe KS-. Avant d'autoriser une recherche publique de commandes dans une base cloud, le code devra être remplacé par un identifiant plus long, imprévisible et résistant aux tentatives répétées. Le suivi public devra utiliser une fonction serveur qui ne retourne qu'une projection minimale; il ne devra pas permettre d'énumérer les commandes.

La prochaine modification de code devra être coordonnée avec le SQL (création de commande, publication du suivi, mise à jour du statut et gestion admin). Ne pas exposer de données client via une table publique ou un canal Realtime général.
