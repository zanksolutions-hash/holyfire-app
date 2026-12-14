"""Révoque les certificats de développement Apple laissés par les compilations précédentes.

Chaque compilation sur GitHub crée un certificat « Apple Development » neuf (sa clé privée disparaît
avec la machine). Apple en limite le nombre : sans ménage, la signature finit par échouer.
Les certificats de distribution ne sont jamais touchés.

Usage : python3 certificats.py <AuthKey.p8> <KID> <ISSUER>
"""
import json
import sys
import time
import urllib.request

import jwt  # pyjwt[crypto]

API = "https://api.appstoreconnect.apple.com/v1/certificates"
TYPES = {"DEVELOPMENT", "IOS_DEVELOPMENT"}


def jeton(cle, kid, iss):
    maintenant = int(time.time())
    return jwt.encode({"iss": iss, "iat": maintenant, "exp": maintenant + 900, "aud": "appstoreconnect-v1"},
                      cle, algorithm="ES256", headers={"kid": kid, "typ": "JWT"})


def appel(methode, url, jt):
    req = urllib.request.Request(url, method=methode, headers={"Authorization": f"Bearer {jt}"})
    with urllib.request.urlopen(req, timeout=30) as r:
        corps = r.read()
        return json.loads(corps) if corps else None


def main():
    chemin, kid, iss = sys.argv[1:4]
    with open(chemin) as f:
        jt = jeton(f.read(), kid, iss)
    certificats = appel("GET", API + "?limit=200&fields[certificates]=certificateType,name,displayName", jt)["data"]
    dev = [c for c in certificats if c["attributes"].get("certificateType") in TYPES]
    print(f"{len(certificats)} certificats, {len(dev)} de développement à révoquer")
    for c in dev:
        try:
            appel("DELETE", f"{API}/{c['id']}", jt)
            print("révoqué :", c["attributes"].get("displayName") or c["attributes"].get("name"))
        except Exception as e:  # un échec ne doit pas bloquer la compilation
            print("non révoqué :", c["id"], e)


if __name__ == "__main__":
    main()
