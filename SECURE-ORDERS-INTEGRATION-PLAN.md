# KARASUP — Plan d'intégration des commandes cloud (étape préparatoire)

**État : plan de travail uniquement. Aucun code du site modifié et aucun SQL exécuté.**

## État constaté dans app.js
- `Store.mode` est `supabase` lorsque Supabase est configuré, sinon `local`.
- `Store.watch/set/get/del` connectent actuellement le catalogue à `karasup_data`; les commandes et suivis utilisent encore le stockage navigateur.
- L'inscription de commande (`submit`) sauvegarde le modèle complet dans `Store.set("orders", ...)` et un objet de suivi séparé.
- `updateOrder` modifie le stockage des commandes et du suivi; `syncDispatch` possède une garde legacy `Store.mode !== "cloud"`, alors que le mode actuel est `supabase`.
- Les RPC SQL de soumission, suivi public et administration sont des brouillons et ne sont pas activés.

## Plan d'intégration proposé (par petites étapes)
1. **Ne pas supprimer le stockage local existant.** Garder une voie de repli de développement, mais ne pas prétendre que les commandes sont cloud tant que la connexion n'est pas validée.
2. Ajouter une méthode dédiée `Store.submitSecureOrder(payload)` appelant `karasup_submit_order`. Pour les produits tiers, bloquer temporairement le paiement/commande cloud ou les traiter séparément après validation d'une RPC, car le RPC draft ne gère que p01-p30.
3. Adapter l'enregistrement au retour de RPC : utiliser le tracking_code serveur; ne pas générer ni accepter un total/prix client comme vérité.
4. Ajouter `Store.adminListSecureOrders()` qui appelle `karasup_admin_list_orders` seulement après session Auth, et mapper les résultats en modèle UI en tenant compte des champs du payload.
5. Adapter `updateOrder` avec `karasup_admin_set_order_status`, puis rafraîchir les commandes. Éviter d'écrire directement dans les tables privées depuis le navigateur.
6. Pour le suivi public, appeler `karasup_track_order`; n'afficher que statut, mode, libellé livreur et date de mise à jour. Aucun détail client.
7. Revoir l'assignation des livreurs : elle reste hors périmètre des RPC draft actuelles.
8. Tester d'abord en environnement séparé : compte admin, compte non-admin, commande standard, code incorrect, statut mis à jour, erreurs de réseau, produits indisponibles, et protections RLS.
9. Déployer seulement après revue des SQL, catalogue seedé et contrôles anti-abus (limitation de débit, surveillance, gestion des frais).

## Conditions avant mise en service
- Les SQL sont relus et exécutés par le propriétaire dans un environnement de test.
- Le catalogue cloud contient des prix vérifiés pour p01-p30.
- Les frais de livraison et validation GPS sont recalculés/validés côté serveur.
- Le suivi public est limité et protégé contre l'abus.
- Aucun accès direct public à la table privée ou au suivi n'est accordé.
- Tests réels passés; aucune confirmation de tests n'est actuellement disponible.


## Etat de l'integration frontend (brouillon, decembre 2026)

Le fichier `app.js` contient maintenant un adaptateur initial pour les RPC de commandes securisees :
- lecture des commandes admin via `karasup_admin_list_orders`;
- mise a jour du statut via `karasup_admin_set_order_status`;
- envoi et suivi via `karasup_submit_order` et `karasup_track_order`;
- bouton d'actualisation manuelle des commandes cloud.

**Le commutateur `CONFIG.secureOrdersRpc` reste a `false` par securite.** Ne le passer a `true` qu'apres execution controlee des migrations/RPC SQL, seed du catalogue, test admin/non-admin et test de commande/suivi. Tant qu'il est a `false`, le site conserve son chemin de stockage existant.

Limites du premier adaptateur :
- seulement retrait en magasin et produits standards `p01` a `p30` pour l'envoi cloud;
- commandes en livraison et produits des boutiques partenaires bloquees dans le chemin cloud (pas de fallback local silencieux);
- affectation cloud des livreurs non integree;
- frais de livraison non calcules par le serveur dans le RPC actuel;
- liste admin actualisee manuellement, pas de temps reel;
- aucun script SQL execute et aucun test navigateur confirme.
