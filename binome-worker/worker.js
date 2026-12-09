// Binôme de Holy Fire : chacun voit la flamme de l'autre et peut lui envoyer « je prie pour toi ».
// Données gardées : prénom choisi, série, niveau, missions du jour. Aucun e-mail, aucune IP, aucun contenu de prière.
const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const DELAI_PRIERE = 10 * 60 * 1000;

const json = (o, statut = 200) =>
  new Response(JSON.stringify(o), { status: statut, headers: { 'content-type': 'application/json; charset=utf-8' } });

function hasard(n) {
  const b = new Uint8Array(n);
  crypto.getRandomValues(b);
  return [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
}

function nouveauCode() {
  const b = new Uint8Array(6);
  crypto.getRandomValues(b);
  return [...b].map((x) => ALPHABET[x % ALPHABET.length]).join('');
}

const propre = (s, n) => String(s ?? '').replace(/[\u0000-\u001f\u007f]/g, '').trim().slice(0, n);
const entier = (x, max) => {
  const n = Math.floor(Number(x));
  return Number.isFinite(n) ? Math.max(0, Math.min(max, n)) : 0;
};
const jour = (s) => (/^\d{4}-\d{2}-\d{2}$/.test(String(s ?? '')) ? String(s) : '');

const lire = (env, id) => env.BINOME.get('u:' + id, 'json');
const ecrire = (env, u) => env.BINOME.put('u:' + u.id, JSON.stringify(u));

function vue(p) {
  if (!p) return null;
  const e = p.etat || {};
  return {
    prenom: p.prenom,
    serie: e.serie ?? 0,
    rang: e.rang ?? 0,
    missions: e.missions ?? 0,
    jour: e.jour ?? '',
    dernierJour: e.dernierJour ?? '',
  };
}

async function partenaireDe(env, u) {
  if (!u.binome) return null;
  const p = await lire(env, u.binome);
  return p && p.binome === u.id ? p : null;
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === 'GET' && url.pathname === '/') return json({ service: 'holyfire-binome', ok: true });
    if (req.method !== 'POST') return json({ erreur: 'Méthode non admise.' }, 405);

    let b;
    try {
      b = await req.json();
    } catch {
      return json({ erreur: 'Requête illisible.' }, 400);
    }
    const chemin = url.pathname;

    if (chemin === '/inscrire') {
      const prenom = propre(b.prenom, 30);
      if (!prenom) return json({ erreur: 'Choisis un prénom.' }, 400);
      let code = nouveauCode();
      for (let i = 0; i < 8 && (await env.BINOME.get('c:' + code)); i++) code = nouveauCode();
      const u = { id: crypto.randomUUID(), secret: hasard(24), code, prenom, binome: null, etat: {}, recues: [], cree: Date.now() };
      await ecrire(env, u);
      await env.BINOME.put('c:' + code, u.id);
      return json({ id: u.id, secret: u.secret, code });
    }

    if (typeof b.id !== 'string' || typeof b.secret !== 'string') return json({ erreur: 'Compte binôme inconnu.' }, 401);
    const u = await lire(env, b.id);
    if (!u || u.secret !== b.secret) return json({ erreur: 'Compte binôme inconnu.' }, 401);

    if (chemin === '/etat') {
      u.prenom = propre(b.prenom, 30) || u.prenom;
      u.etat = {
        serie: entier(b.serie, 100000),
        rang: entier(b.rang, 4),
        missions: entier(b.missions, 3),
        jour: jour(b.jour),
        dernierJour: jour(b.dernierJour),
        maj: Date.now(),
      };
      const recues = u.recues || [];
      u.recues = [];
      await ecrire(env, u);
      return json({ partenaire: vue(await partenaireDe(env, u)), recues });
    }

    if (chemin === '/lier') {
      const code = propre(b.code, 6).toUpperCase();
      const pid = await env.BINOME.get('c:' + code);
      if (!pid || pid === u.id) return json({ erreur: 'Ce code ne correspond à personne.' }, 404);
      const p = await lire(env, pid);
      if (!p) return json({ erreur: 'Ce code ne correspond à personne.' }, 404);
      if (p.binome && p.binome !== u.id) return json({ erreur: 'Cette personne a déjà un binôme.' }, 409);
      const ancien = await partenaireDe(env, u);
      if (ancien && ancien.id !== p.id) {
        ancien.binome = null;
        await ecrire(env, ancien);
      }
      u.binome = p.id;
      p.binome = u.id;
      await ecrire(env, u);
      await ecrire(env, p);
      return json({ partenaire: vue(p), recues: [] });
    }

    if (chemin === '/delier') {
      const p = await partenaireDe(env, u);
      if (p) {
        p.binome = null;
        await ecrire(env, p);
      }
      u.binome = null;
      await ecrire(env, u);
      return json({ partenaire: null, recues: [] });
    }

    if (chemin === '/prier') {
      const p = await partenaireDe(env, u);
      if (!p) return json({ erreur: "Tu n'as pas encore de binôme." }, 400);
      if (u.dernierePriere && Date.now() - u.dernierePriere < DELAI_PRIERE)
        return json({ erreur: 'Ta prière est déjà partie. Réessaie dans quelques minutes.' }, 429);
      p.recues = [...(p.recues || []), { prenom: u.prenom, le: Date.now() / 1000 }].slice(-20);
      u.dernierePriere = Date.now();
      await ecrire(env, p);
      await ecrire(env, u);
      return json({ partenaire: vue(p), recues: [] });
    }

    if (chemin === '/supprimer') {
      const p = await partenaireDe(env, u);
      if (p) {
        p.binome = null;
        await ecrire(env, p);
      }
      await env.BINOME.delete('c:' + u.code);
      await env.BINOME.delete('u:' + u.id);
      return json({ partenaire: null, recues: [] });
    }

    return json({ erreur: 'Adresse inconnue.' }, 404);
  },
};
