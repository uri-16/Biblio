"""
=============================================================
  BIBLIOTHÈQUE — API Backend Flask + MySQL
  Fichier : app.py
  Lancer  : python app.py
  Port    : http://localhost:5000
=============================================================
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
import mysql.connector
from mysql.connector import Error
import os

app = Flask(__name__)
CORS(app)  # Autorise l'interface HTML à appeler cette API

# ── Configuration MySQL ─────────────────────────────────────
# Modifiez ces valeurs selon votre installation MySQL locale
DB_CONFIG = {
    "host":     "localhost",
    "port":     3306,
    "user":     "root",          # votre utilisateur MySQL
    "password": "",              # votre mot de passe MySQL
    "database": "bibliotheque",
    "charset":  "utf8mb4"
}

# ── Connexion à la base ─────────────────────────────────────
def get_db():
    """Retourne une connexion MySQL active."""
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        return conn
    except Error as e:
        raise ConnectionError(f"Impossible de se connecter à MySQL : {e}")

def query(sql, params=None, fetch=True):
    """Exécute une requête et retourne les résultats."""
    conn = get_db()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(sql, params or ())
        if fetch:
            result = cursor.fetchall()
        else:
            conn.commit()
            result = {"affected_rows": cursor.rowcount, "lastrowid": cursor.lastrowid}
        return result
    finally:
        cursor.close()
        conn.close()

def err(msg, code=400):
    """Retourne une réponse d'erreur JSON."""
    return jsonify({"success": False, "error": msg}), code

def ok(data=None, msg="OK"):
    """Retourne une réponse de succès JSON."""
    return jsonify({"success": True, "message": msg, "data": data})


# ════════════════════════════════════════════════════════════
#  ROUTE DE TEST — vérifier la connexion
# ════════════════════════════════════════════════════════════
@app.route("/api/ping")
def ping():
    try:
        rows = query("SELECT COUNT(*) AS nb FROM LIVRE")
        return ok({"livres": rows[0]["nb"]}, "Connexion MySQL réussie ✅")
    except Exception as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  STATISTIQUES — tableau de bord
# ════════════════════════════════════════════════════════════
@app.route("/api/stats")
def stats():
    try:
        res = {
            "livres":      query("SELECT COUNT(*) AS n FROM LIVRE")[0]["n"],
            "exemplaires": query("SELECT COUNT(*) AS n FROM EXEMPLAIRE")[0]["n"],
            "inscrits":    query("SELECT COUNT(*) AS n FROM INSCRIT")[0]["n"],
            "auteurs":     query("SELECT COUNT(*) AS n FROM AUTEUR")[0]["n"],
            "emprunts_actifs": query("SELECT COUNT(*) AS n FROM EMPRUNT WHERE Date_retour IS NULL")[0]["n"],
            "retards": query("""
                SELECT COUNT(*) AS n FROM EMPRUNT
                WHERE Date_retour IS NULL
                  AND DATEDIFF(CURDATE(), DATE_ADD(Date_emprunt, INTERVAL Delai DAY)) > 0
            """)[0]["n"],
            "genres": query("""
                SELECT T.Libelle AS genre, COUNT(*) AS nb
                FROM LIVRE L JOIN TYPE_LIVRE T ON L.TYP_ID = T.TYP_ID
                GROUP BY T.Libelle ORDER BY nb DESC
            """),
            "emprunts_actifs_liste": query("""
                SELECT E.EMP_ID, E.REFERENCE, E.Date_emprunt, E.Delai,
                       DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY) AS echeance,
                       CONCAT(I.Prenoms, ' ', I.Nom) AS inscrit,
                       DATEDIFF(CURDATE(), DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY)) AS jours_retard
                FROM EMPRUNT E JOIN INSCRIT I ON E.NUM_INSCRIT = I.NUM_INSCRIT
                WHERE E.Date_retour IS NULL
                ORDER BY echeance
            """),
            "top_fidelite": query("""
                SELECT NUM_INSCRIT, Nom, Prenoms, Email, score_fidelite
                FROM INSCRIT ORDER BY score_fidelite DESC LIMIT 5
            """)
        }
        return ok(res)
    except Exception as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  TABLES — lecture complète
# ════════════════════════════════════════════════════════════
@app.route("/api/table/<nom>")
def get_table(nom):
    """Retourne le contenu d'une table avec jointures lisibles."""
    tables = {
        "LIVRE": """
            SELECT L.LIV_ID AS ID, L.Titre, L.Annee_parution AS Annee,
                   T.Libelle AS Genre, L.Resume
            FROM LIVRE L JOIN TYPE_LIVRE T ON L.TYP_ID = T.TYP_ID
            ORDER BY L.LIV_ID
        """,
        "AUTEUR": """
            SELECT A.AUT_ID AS ID, A.Nom, A.Prenoms,
                   A.Date_naissance, P.Libelle AS Pays
            FROM AUTEUR A JOIN PAYS P ON A.PAY_ID = P.PAY_ID
            ORDER BY A.Nom
        """,
        "INSCRIT": """
            SELECT NUM_INSCRIT AS ID, Nom, Prenoms, Adresse,
                   Phone AS Tel, Email, score_fidelite
            FROM INSCRIT ORDER BY Nom
        """,
        "EXEMPLAIRE": """
            SELECT EX.REFERENCE, L.Titre AS Livre, ED.Libelle AS Edition,
                   CASE WHEN EXISTS (
                       SELECT 1 FROM EMPRUNT EM
                       WHERE EM.REFERENCE = EX.REFERENCE AND EM.Date_retour IS NULL
                   ) THEN 'Emprunté' ELSE 'Disponible' END AS Statut
            FROM EXEMPLAIRE EX
            JOIN LIVRE L ON EX.LIV_ID = L.LIV_ID
            JOIN EDITION ED ON EX.EDI_ID = ED.EDI_ID
            ORDER BY EX.REFERENCE
        """,
        "EMPRUNT": """
            SELECT E.EMP_ID AS ID, E.REFERENCE,
                   CONCAT(I.Prenoms,' ',I.Nom) AS Inscrit,
                   E.Date_emprunt,
                   CONCAT(E.Delai,' j') AS Delai,
                   DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY) AS Echeance,
                   E.Date_retour AS Retour
            FROM EMPRUNT E JOIN INSCRIT I ON E.NUM_INSCRIT = I.NUM_INSCRIT
            ORDER BY E.EMP_ID DESC
        """,
        "TYPE_LIVRE": "SELECT TYP_ID AS ID, Libelle FROM TYPE_LIVRE",
        "EDITION":    "SELECT EDI_ID AS ID, Libelle FROM EDITION",
        "PAYS":       "SELECT PAY_ID AS ID, Libelle FROM PAYS",
    }
    if nom not in tables:
        return err(f"Table inconnue : {nom}")
    try:
        rows = query(tables[nom])
        # Convertir les dates en string pour JSON
        for row in rows:
            for k, v in row.items():
                if hasattr(v, 'isoformat'):
                    row[k] = v.isoformat()
        return ok(rows)
    except Exception as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  INSERTS — ajouter des enregistrements
# ════════════════════════════════════════════════════════════
@app.route("/api/livre", methods=["POST"])
def add_livre():
    d = request.json
    titre  = (d.get("titre") or "").strip()
    annee  = d.get("annee")
    typ_id = d.get("typ_id")
    resume = d.get("resume", "")
    if not titre:
        return err("Le titre est obligatoire.")
    if not typ_id:
        return err("Le type est obligatoire.")
    try:
        r = query(
            "INSERT INTO LIVRE (Titre, Annee_parution, Resume, TYP_ID) VALUES (%s,%s,%s,%s)",
            (titre, annee or None, resume, typ_id), fetch=False
        )
        return ok({"id": r["lastrowid"]}, f'Livre "{titre}" inséré.')
    except Error as e:
        return err(str(e), 500)


@app.route("/api/inscrit", methods=["POST"])
def add_inscrit():
    d = request.json
    nom     = (d.get("nom") or "").strip()
    prenoms = (d.get("prenoms") or "").strip()
    adresse = d.get("adresse", "")
    phone   = d.get("phone", "")
    email   = (d.get("email") or "").strip()
    if not nom or not prenoms or not email:
        return err("Nom, prénoms et e-mail sont obligatoires.")
    import re
    if not re.match(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$', email):
        return err("Format e-mail invalide.")
    try:
        r = query(
            "INSERT INTO INSCRIT (Nom, Prenoms, Adresse, Phone, Email) VALUES (%s,%s,%s,%s,%s)",
            (nom, prenoms, adresse or None, phone or None, email), fetch=False
        )
        return ok({"id": r["lastrowid"]}, f"{prenoms} {nom} inscrit(e).")
    except Error as e:
        if "Duplicate" in str(e):
            return err("Cet e-mail est déjà utilisé. (Contrainte UNIQUE)")
        return err(str(e), 500)


@app.route("/api/exemplaire", methods=["POST"])
def add_exemplaire():
    d   = request.json
    ref = (d.get("reference") or "").strip().upper()
    liv = d.get("liv_id")
    edi = d.get("edi_id")
    if not ref or not liv or not edi:
        return err("Référence, livre et édition sont obligatoires.")
    import re
    if not re.match(r'^[A-Z0-9]+$', ref):
        return err("La référence doit contenir uniquement des lettres et chiffres.")
    try:
        query("INSERT INTO EXEMPLAIRE (REFERENCE, LIV_ID, EDI_ID) VALUES (%s,%s,%s)",
              (ref, liv, edi), fetch=False)
        return ok({"reference": ref}, f"Exemplaire {ref} ajouté.")
    except Error as e:
        if "Duplicate" in str(e):
            return err(f"La référence {ref} existe déjà. (Contrainte PRIMARY KEY)")
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  REQUÊTES SQL DU PROJET
# ════════════════════════════════════════════════════════════
@app.route("/api/requete/auteurs-prolifiques")
def req_auteurs():
    genre = request.args.get("genre", "Science Fiction")
    seuil = int(request.args.get("seuil", 1))
    try:
        rows = query("""
            SELECT A.AUT_ID, A.Nom, A.Prenoms, P.Libelle AS Pays,
                   COUNT(E.LIV_ID) AS nb_livres
            FROM AUTEUR A
              JOIN ECRIRE     E ON A.AUT_ID = E.AUT_ID
              JOIN LIVRE      L ON E.LIV_ID = L.LIV_ID
              JOIN TYPE_LIVRE T ON L.TYP_ID = T.TYP_ID
              JOIN PAYS       P ON A.PAY_ID = P.PAY_ID
            WHERE T.Libelle = %s
            GROUP BY A.AUT_ID, A.Nom, A.Prenoms, P.Libelle
            HAVING COUNT(E.LIV_ID) > %s
            ORDER BY nb_livres DESC
        """, (genre, seuil))
        return ok(rows)
    except Exception as e:
        return err(str(e), 500)


@app.route("/api/requete/taux-occupation")
def req_taux():
    try:
        rows = query("""
            SELECT L.LIV_ID, L.Titre,
                   COUNT(EX.REFERENCE) AS total_exemplaires,
                   SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL
                       THEN 1 ELSE 0 END) AS nb_empruntes,
                   ROUND(
                     SUM(CASE WHEN EM.Date_retour IS NULL AND EM.EMP_ID IS NOT NULL
                         THEN 1 ELSE 0 END) * 100.0 / COUNT(EX.REFERENCE), 2
                   ) AS taux_pct
            FROM LIVRE L
              JOIN EXEMPLAIRE EX ON L.LIV_ID = EX.LIV_ID
              LEFT JOIN EMPRUNT EM ON EX.REFERENCE = EM.REFERENCE
                                  AND EM.Date_retour IS NULL
            GROUP BY L.LIV_ID, L.Titre
            ORDER BY taux_pct DESC
        """)
        return ok(rows)
    except Exception as e:
        return err(str(e), 500)


@app.route("/api/requete/retards")
def req_retards():
    seuil = int(request.args.get("seuil", 10))
    try:
        rows = query("""
            SELECT DISTINCT I.NUM_INSCRIT, I.Nom, I.Prenoms, I.Phone,
                   EM.EMP_ID, EM.REFERENCE, EM.Date_emprunt, EM.Delai,
                   DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY) AS date_echeance,
                   DATEDIFF(CURDATE(),
                     DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY)) AS jours_retard
            FROM INSCRIT I
              JOIN EMPRUNT EM ON I.NUM_INSCRIT = EM.NUM_INSCRIT
            WHERE EM.Date_retour IS NULL
              AND DATEDIFF(CURDATE(),
                    DATE_ADD(EM.Date_emprunt, INTERVAL EM.Delai DAY)) > %s
            ORDER BY jours_retard DESC
        """, (seuil,))
        for r in rows:
            for k, v in r.items():
                if hasattr(v, 'isoformat'):
                    r[k] = v.isoformat()
        return ok(rows)
    except Exception as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  EMPRUNTS — créer / rendre
# ════════════════════════════════════════════════════════════
@app.route("/api/emprunt", methods=["POST"])
def creer_emprunt():
    d     = request.json
    ref   = d.get("reference")
    ins   = d.get("num_inscrit")
    date  = d.get("date_emprunt")
    delai = d.get("delai")
    if not all([ref, ins, date, delai]):
        return err("Tous les champs sont obligatoires.")
    if not (1 <= int(delai) <= 30):
        return err("Le délai doit être entre 1 et 30 jours. (Contrainte CHECK)")
    try:
        r = query(
            "INSERT INTO EMPRUNT (Date_emprunt, Delai, REFERENCE, NUM_INSCRIT) VALUES (%s,%s,%s,%s)",
            (date, delai, ref, ins), fetch=False
        )
        return ok({"id": r["lastrowid"]}, "Emprunt créé.")
    except Error as e:
        # Le trigger tg_verif_dispo renvoie SQLSTATE 45000
        if "45000" in str(e) or "déjà emprunté" in str(e).lower() or "already" in str(e).lower():
            return err(f"TRIGGER tg_verif_dispo : {e}", 409)
        return err(str(e), 500)


@app.route("/api/emprunt/<int:emp_id>/retour", methods=["PUT"])
def retour_emprunt(emp_id):
    d    = request.json
    date = d.get("date_retour")
    if not date:
        return err("La date de retour est obligatoire.")
    try:
        # Le trigger tg_score_fidelite se déclenche automatiquement ici
        r = query(
            "UPDATE EMPRUNT SET Date_retour = %s WHERE EMP_ID = %s AND Date_retour IS NULL",
            (date, emp_id), fetch=False
        )
        if r["affected_rows"] == 0:
            return err("Emprunt introuvable ou déjà rendu.")
        # Lire le nouveau score de l'inscrit concerné
        score_info = query("""
            SELECT I.Nom, I.Prenoms, I.score_fidelite,
                   E.Date_emprunt, E.Delai, E.Date_retour,
                   DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY) AS echeance
            FROM EMPRUNT E JOIN INSCRIT I ON E.NUM_INSCRIT = I.NUM_INSCRIT
            WHERE E.EMP_ID = %s
        """, (emp_id,))
        r2 = score_info[0]
        for k, v in r2.items():
            if hasattr(v, 'isoformat'):
                r2[k] = v.isoformat()
        return ok(r2, "Retour enregistré. Trigger tg_score_fidelite exécuté.")
    except Exception as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  PROCÉDURE STOCKÉE — sp_stats_auteur
# ════════════════════════════════════════════════════════════
@app.route("/api/procedure/stats-auteur/<int:aut_id>")
def stats_auteur(aut_id):
    try:
        conn   = get_db()
        cursor = conn.cursor(dictionary=True)
        cursor.callproc("sp_stats_auteur", [aut_id])
        results = []
        for res in cursor.stored_results():
            rows = res.fetchall()
            for r in rows:
                for k, v in r.items():
                    if hasattr(v, 'isoformat'):
                        r[k] = v.isoformat()
                results.append(r)
        cursor.close()
        conn.close()
        return ok(results[0] if results else {})
    except Error as e:
        return err(str(e), 500)


# ════════════════════════════════════════════════════════════
#  LISTES DE RÉFÉRENCE — pour peupler les <select>
# ════════════════════════════════════════════════════════════
@app.route("/api/ref/types")
def ref_types():
    return ok(query("SELECT TYP_ID AS id, Libelle AS label FROM TYPE_LIVRE ORDER BY Libelle"))

@app.route("/api/ref/livres")
def ref_livres():
    return ok(query("SELECT LIV_ID AS id, Titre AS label FROM LIVRE ORDER BY Titre"))

@app.route("/api/ref/editions")
def ref_editions():
    return ok(query("SELECT EDI_ID AS id, Libelle AS label FROM EDITION ORDER BY Libelle"))

@app.route("/api/ref/inscrits")
def ref_inscrits():
    return ok(query("SELECT NUM_INSCRIT AS id, CONCAT(Prenoms,' ',Nom) AS label FROM INSCRIT ORDER BY Nom"))

@app.route("/api/ref/auteurs")
def ref_auteurs():
    return ok(query("SELECT AUT_ID AS id, CONCAT(Prenoms,' ',Nom) AS label FROM AUTEUR ORDER BY Nom"))

@app.route("/api/ref/exemplaires")
def ref_exemplaires():
    rows = query("""
        SELECT EX.REFERENCE AS id,
               CONCAT(EX.REFERENCE, ' — ', L.Titre,
                      CASE WHEN EXISTS(
                          SELECT 1 FROM EMPRUNT EM
                          WHERE EM.REFERENCE=EX.REFERENCE AND EM.Date_retour IS NULL
                      ) THEN ' [⚠ Emprunté]' ELSE ' [✔ Disponible]' END) AS label,
               CASE WHEN EXISTS(
                   SELECT 1 FROM EMPRUNT EM
                   WHERE EM.REFERENCE=EX.REFERENCE AND EM.Date_retour IS NULL
               ) THEN 1 ELSE 0 END AS emprunte
        FROM EXEMPLAIRE EX JOIN LIVRE L ON EX.LIV_ID = L.LIV_ID
        ORDER BY EX.REFERENCE
    """)
    return ok(rows)

@app.route("/api/ref/emprunts-actifs")
def ref_emprunts_actifs():
    rows = query("""
        SELECT E.EMP_ID AS id,
               CONCAT('#',E.EMP_ID,' — ',E.REFERENCE,' (',I.Prenoms,' ',I.Nom,
                      ') | limite: ', DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY)) AS label,
               DATE_ADD(E.Date_emprunt, INTERVAL E.Delai DAY) AS echeance
        FROM EMPRUNT E JOIN INSCRIT I ON E.NUM_INSCRIT = I.NUM_INSCRIT
        WHERE E.Date_retour IS NULL
        ORDER BY echeance
    """)
    for r in rows:
        for k, v in r.items():
            if hasattr(v, 'isoformat'):
                r[k] = v.isoformat()
    return ok(rows)


# ════════════════════════════════════════════════════════════
if __name__ == "__main__":
    print("=" * 55)
    print("  BIBLIOTHÈQUE API — Flask + MySQL")
    print("  URL : http://localhost:5000")
    print("  Test: http://localhost:5000/api/ping")
    print("=" * 55)
    app.run(debug=True, host="0.0.0.0", port=5000)
