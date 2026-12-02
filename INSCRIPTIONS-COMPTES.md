# Comptes clients KARASUP

## Fonctionnalités ajoutées
- Page **Mon compte** accessible depuis la navigation.
- Inscription avec prénom, nom, email, téléphone, lieu de résidence et mot de passe.
- Connexion / déconnexion par Supabase Auth.
- Affichage du profil personnel après connexion.
- Liste des inscriptions dans **Gestion → Inscriptions clients** (100 dernières).
- Notification en temps réel à l'administrateur connecté lorsqu'un nouveau profil est créé.
- Les mots de passe ne sont jamais enregistrés dans la table des profils ni visibles par l'administrateur.
- Le compte client ne reçoit pas les droits de gestion : l'accès administrateur est limité à l'UID configuré dans \`app.js\`.

## Activation obligatoire dans Supabase
1. Ouvrir le projet Supabase utilisé par KARASUP.
2. Aller dans **SQL Editor**.
3. Ouvrir le fichier du dépôt \`supabase-profiles.sql\`, copier tout son contenu et l'exécuter.
4. Dans **Authentication → Providers**, vérifier que le fournisseur **Email** est activé.
5. Dans **Authentication → URL Configuration**, renseigner l'URL du site KARASUP comme Site URL et ajouter cette même URL aux Redirect URLs autorisées.
6. Vérifier que l'UID de l'administrateur dans \`app.js\` et \`supabase-profiles.sql\` correspond bien au compte administrateur existant.

Si la confirmation d'email est activée, le visiteur doit confirmer son adresse avant de pouvoir se connecter. Le profil est créé par le déclencheur SQL dès la création du compte Auth.

## Où l'administrateur voit les informations
Connectez-vous au compte administrateur, puis ouvrez **Gestion**. La section **Inscriptions clients** affiche le nom, email, téléphone, lieu de résidence et la date d'inscription. Si l'administrateur est connecté au moment d'une nouvelle inscription, une notification s'affiche; le bouton **Actualiser** permet aussi de recharger la liste.

Cette version envoie une notification dans le site à l'administrateur connecté. Elle n'envoie pas encore d'email externe/SMS. Pour cela, il faudra configurer un service de notification côté serveur (par exemple une fonction Supabase Edge avec un fournisseur email), sans exposer de clé secrète dans le JavaScript du site.

## Test conseillé
Créer un compte client avec une adresse de test, confirmer l'email si demandé, se connecter, puis vérifier que le profil s'affiche. Ensuite se déconnecter du client et se connecter avec le compte administrateur pour vérifier que le profil apparaît dans **Gestion → Inscriptions clients**. Tester enfin qu'un compte client ne peut pas ouvrir les pages de gestion.
