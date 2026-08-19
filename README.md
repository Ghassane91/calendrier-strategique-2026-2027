# Calendrier stratégique 2026 — 2027

Calendrier des événements défense, sécurité, technologie et risque géopolitique.
Maroc, Afrique francophone, international. Site statique en un seul fichier, sans dépendance de build.

- **13 événements** à dates arrêtées, de septembre 2026 à novembre 2027
- **5 rendez-vous en veille**, dates non encore publiées
- Filtres par secteur, marqueur IA transversal, filtre Maroc
- Délai restant calculé automatiquement à l'ouverture de la page
- Responsive mobile → bureau, feuille d'impression incluse

---

## 1. Hébergement

Le site est publié via **GitHub Pages**, servi directement depuis la branche `main`.

**URL publique :** https://ghassane91.github.io/calendrier-strategique-2026-2027/

Aucune étape de build : GitHub sert `index.html` tel quel. Le fichier `.nojekyll`
désactive le traitement Jekyll, inutile ici.

### Réactiver ou vérifier la configuration

Dans le dépôt : **Settings → Pages → Build and deployment**
→ Source : **Deploy from a branch** → Branch : **main** / dossier **/ (root)** → Save.

### Domaine sur mesure (facultatif)

Pour servir le site sur `calendrier.tondomaine.ma` :

1. Chez ton registrar, créer un enregistrement DNS `CNAME` :
   `calendrier` → `ghassane91.github.io`
2. Dans **Settings → Pages → Custom domain**, saisir `calendrier.tondomaine.ma`
3. Cocher **Enforce HTTPS** une fois le certificat émis (quelques minutes)

---

## 2. Mettre à jour le calendrier

Tout tient dans `index.html`. Pour ajouter un événement, dupliquer un bloc `<article class="row">` dans le trimestre voulu :

```html
<article class="row" data-sector="securite" data-ia="1" data-maroc="1" data-start="2027-05-12">
  <div class="when"><span class="d">12—14</span><span class="m">Mai 2027</span></div>
  <div class="what">
    <h3>Nom de l'événement</h3>
    <p class="where">Ville, Pays</p>
    <p class="note">Description et intérêt stratégique.</p>
    <a class="src" href="https://exemple.com/" target="_blank" rel="noopener">exemple.com</a>
  </div>
  <div class="meta">
    <div class="tags"><span class="tag securite">Sécurité</span><span class="tag ia">IA</span></div>
    <span class="status"><span class="dot"></span>Date confirmée</span>
    <span class="eta" data-eta></span>
  </div>
</article>
```

| Attribut | Rôle | Valeurs |
|---|---|---|
| `data-sector` | secteur, pilote le filtre et la couleur | `defense`, `securite`, `tech`, `geo` |
| `data-start` | date de début, pilote le compte à rebours | `AAAA-MM-JJ` |
| `data-ia` | marqueur IA transversal | `1` ou absent |
| `data-maroc` | événement au Maroc | `1` ou absent |

Pour un événement dont les dates ne sont pas fermes, remplacer
`<span class="status">` par `<span class="status tentative">` et le libellé par « Dates à verrouiller ».

Les compteurs en haut de page (total, Maroc, IA) se recalculent seuls.

### Modifier directement depuis GitHub

Le plus simple : ouvrir `index.html` dans le dépôt, cliquer sur le crayon **Edit**,
modifier, puis **Commit changes**. Le site est republié en une à deux minutes.

### Ou en local

```bash
git clone https://github.com/Ghassane91/calendrier-strategique-2026-2027.git
cd calendrier-strategique-2026-2027
# ... modifications de index.html ...
git commit -am "Mise à jour du calendrier"
git push
```

---

## 3. Déploiement alternatif sur VPS (Docker)

Si tu préfères héberger sur ton propre serveur plutôt que sur GitHub Pages :

```bash
docker compose up -d --build
```

Le site répond alors sur `http://IP-DU-VPS:8080`.

Pour un accès en HTTPS sur un domaine, placer un reverse proxy devant
(Caddy, Traefik ou Nginx Proxy Manager) et faire pointer le domaine sur le port `8080`.

Arrêt et mise à jour :

```bash
docker compose down          # arrêt
docker compose up -d --build # redéploiement après modification de index.html
```

---

## Structure

```
.
├── index.html          # le site complet (HTML + CSS + JS)
├── .nojekyll           # désactive le traitement Jekyll de Pages
├── Dockerfile          # image Nginx pour VPS
├── docker-compose.yml  # lancement en une commande
├── nginx.conf          # configuration du serveur
└── README.md
```

## Notes techniques

- Aucune donnée n'est stockée côté navigateur, aucun script tiers de suivi.
- Seule dépendance externe : les polices Google Fonts (Spectral, IBM Plex Sans).
  Sans réseau, la page reste lisible grâce aux polices de repli.
- Dernière vérification des sources : août 2026. Les dates sont à revérifier
  auprès des organisateurs avant tout engagement financier.
