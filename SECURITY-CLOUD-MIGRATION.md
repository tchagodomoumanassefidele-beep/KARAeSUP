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
