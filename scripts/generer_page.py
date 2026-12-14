#!/usr/bin/env python3
"""Genere docs/index.html : page de presentation statique du projet.
A relancer apres ./run.sh pour mettre a jour le code et les sorties affiches.
Usage : python3 scripts/generer_page.py
"""
import html, pathlib, re

RACINE = pathlib.Path(__file__).resolve().parent.parent

def lire(chemin):
    return (RACINE / chemin).read_text(encoding="utf-8").rstrip("\n")

def bloc(chemin, langue=""):
    texte = html.escape(lire(chemin))
    if langue == "cobol":
        # coloration minimale : commentaires et mots cles de division/section
        lignes = []
        for l in texte.split("\n"):
            if len(l) > 6 and l[6] == "*":
                l = f'<span class="com">{l}</span>'
            else:
                l = re.sub(r"\b([A-Z0-9-]+ (DIVISION|SECTION))\b",
                           r'<span class="div">\1</span>', l)
                l = re.sub(r"^(       )(\d{4}-[A-Z0-9-]+\.)",
                           r'\1<span class="par">\2</span>', l)
            lignes.append(l)
        texte = "\n".join(lignes)
    return f"<pre><code>{texte}</code></pre>"

ONGLETS_CODE = [
    ("CSDPREP.cbl", "src/CSDPREP.cbl", "cobol"),
    ("CSDBONS.cbl", "src/CSDBONS.cbl", "cobol"),
    ("CSDEXPRT.cbl", "src/CSDEXPRT.cbl", "cobol"),
    ("CSDCHARG.cbl", "src/CSDCHARG.cbl", "cobol"),
    ("CSDSTOCK.cbl (écran)", "src/CSDSTOCK.cbl", "cobol"),
    ("ARTICLE.cpy", "copy/ARTICLE.cpy", "cobol"),
    ("COMMANDE.cpy", "copy/COMMANDE.cpy", "cobol"),
    ("PREPA.cpy", "copy/PREPA.cpy", "cobol"),
    ("MAGASIN.cpy", "copy/MAGASIN.cpy", "cobol"),
    ("run.sh", "run.sh", ""),
    ("ecran.sh", "ecran.sh", ""),
    ("cobol.sh", "scripts/cobol.sh", ""),
    ("Makefile", "Makefile", ""),
    ("iscobol.properties", "iscobol.properties", ""),
]
ONGLETS_SORTIES = [
    ("BONS.TXT (opérateurs)", "tests/attendu/BONS.TXT"),
    ("RAPPORT.TXT", "tests/attendu/RAPPORT.TXT"),
    ("REJETS.DAT", "tests/attendu/REJETS.DAT"),
    ("PREPA.DAT", "tests/attendu/PREPA.DAT"),
    ("STOCK.csv", "tests/attendu/STOCK.csv"),
    ("COMMANDES.DAT (entree)", "data/COMMANDES.DAT"),
    ("ARTICLES.DAT (entree)", "data/ARTICLES.DAT"),
    ("MAGASINS.DAT (entree)", "data/MAGASINS.DAT"),
]

def onglets(groupe, items):
    boutons, panneaux = [], []
    for i, item in enumerate(items):
        nom, chemin = item[0], item[1]
        langue = item[2] if len(item) > 2 else ""
        actif = " actif" if i == 0 else ""
        boutons.append(f'<button class="onglet{actif}" data-groupe="{groupe}" data-cible="{groupe}-{i}">{html.escape(nom)}</button>')
        panneaux.append(f'<div class="panneau{actif}" id="{groupe}-{i}" data-groupe="{groupe}">{bloc(chemin, langue)}</div>')
    return f'<div class="onglets">{"".join(boutons)}</div>' + "".join(panneaux)

nb_lignes = sum(len(lire(p).split("\n")) for _, p, l in ONGLETS_CODE if l == "cobol")

PAGE = f"""<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Démo COBOL 85 : batch de préparation des livraisons magasins</title>
<style>
:root {{ --fond:#f6f5f1; --carte:#fff; --texte:#1f2328; --doux:#5b6169; --accent:#1f5f8b; --bord:#dedbd2; --code:#14181d; }}
* {{ box-sizing:border-box; }}
body {{ margin:0; font:16px/1.6 system-ui,-apple-system,"Segoe UI",sans-serif; background:var(--fond); color:var(--texte); }}
header {{ background:#12324a; color:#fff; padding:56px 24px 44px; }}
header .contenu, main {{ max-width:1040px; margin:0 auto; }}
header h1 {{ margin:0 0 10px; font-size:2rem; line-height:1.25; }}
header p {{ margin:0; color:#cfdce6; max-width:720px; }}
.badges {{ margin-top:20px; display:flex; flex-wrap:wrap; gap:8px; }}
.badges span {{ background:rgba(255,255,255,.12); border:1px solid rgba(255,255,255,.25); padding:3px 10px; border-radius:999px; font-size:.85rem; }}
main {{ padding:32px 24px 64px; }}
section {{ margin-bottom:44px; }}
h2 {{ font-size:1.35rem; margin:0 0 14px; }}
.grille {{ display:grid; grid-template-columns:repeat(auto-fit,minmax(220px,1fr)); gap:14px; }}
.carte {{ background:var(--carte); border:1px solid var(--bord); border-radius:10px; padding:16px 18px; }}
.carte b {{ display:block; margin-bottom:4px; }}
.carte p {{ margin:0; color:var(--doux); font-size:.95rem; }}
.chiffres {{ display:grid; grid-template-columns:repeat(auto-fit,minmax(150px,1fr)); gap:14px; }}
.chiffres div {{ background:var(--carte); border:1px solid var(--bord); border-radius:10px; padding:14px 18px; }}
.chiffres strong {{ display:block; font-size:1.6rem; color:var(--accent); }}
.chiffres span {{ color:var(--doux); font-size:.9rem; }}
table {{ width:100%; border-collapse:collapse; background:var(--carte); border:1px solid var(--bord); border-radius:10px; overflow:hidden; font-size:.95rem; }}
th, td {{ text-align:left; padding:9px 12px; border-bottom:1px solid var(--bord); vertical-align:top; }}
th {{ background:#eeece6; }}
.onglets {{ display:flex; flex-wrap:wrap; gap:6px; margin-bottom:-1px; }}
.onglet {{ font:inherit; font-size:.88rem; border:1px solid var(--bord); border-bottom:none; background:#e9e7e0; padding:6px 12px; border-radius:8px 8px 0 0; cursor:pointer; }}
.onglet.actif {{ background:var(--code); color:#fff; border-color:var(--code); }}
.panneau {{ display:none; }}
.panneau.actif {{ display:block; }}
pre {{ margin:0; background:var(--code); color:#e6edf3; padding:18px; border-radius:0 10px 10px 10px; overflow:auto; max-height:640px; font:13px/1.5 ui-monospace,"SFMono-Regular",Menlo,Consolas,monospace; }}
pre .com {{ color:#8b949e; }}
pre .div {{ color:#79c0ff; font-weight:600; }}
pre .par {{ color:#ffa657; }}
ol li, ul li {{ margin-bottom:6px; }}
footer {{ text-align:center; color:var(--doux); font-size:.9rem; padding:24px; border-top:1px solid var(--bord); }}
code.inline {{ background:#e9e7e0; padding:1px 6px; border-radius:4px; font-size:.9em; }}
</style>
</head>
<body>
<header><div class="contenu">
  <h1>Batch COBOL 85 de préparation des livraisons magasins</h1>
  <p>Un projet de démonstration pour une plateforme logistique de produits frais : la plateforme reçoit les commandes des magasins, réserve le stock et transmet la préparation aux opérateurs de l'entrepôt, avec un compte rendu d'exploitation et des alertes de réapprovisionnement.</p>
  <p style="margin-top:10px;font-size:.92rem;opacity:.9">Écrit en COBOL 85 standard pour un environnement isCOBOL. isCOBOL demande une licence payante que je n'ai pas : la démo a été compilée et testée avec GnuCOBOL, gratuit, en mode strict COBOL 85.</p>
  <p style="margin-top:18px"><a href="maquette.html" style="display:inline-block;background:#fff;color:#12324a;font-weight:600;padding:9px 18px;border-radius:999px;text-decoration:none">Voir la maquette web de l'outil →</a></p>
  <div class="badges"><span>COBOL 85 standard</span><span>Prévu pour isCOBOL (Veryant)</span><span>Batch de nuit</span><span>SORT + rupture de contrôle</span><span>Tests de non-régression</span><span>Bons de préparation</span><span>Export CSV</span><span>Écran texte (SCREEN SECTION)</span><span>Fichier indexé</span></div>
</div></header>
<main>

<section>
  <h2>Le besoin métier</h2>
  <div class="grille">
    <div class="carte"><b>1. Contrôler</b><p>Chaque ligne de commande est vérifiée. Une ligne fausse est rejetée avec un code et un motif.</p></div>
    <div class="carte"><b>2. Réserver le stock</b><p>Service complet, partiel ou rupture, article par article.</p></div>
    <div class="carte"><b>3. Transmettre aux opérateurs</b><p>Un bon de préparation par magasin, rangé par zone de l'entrepôt, à cocher pendant le prélèvement.</p></div>
    <div class="carte"><b>4. Rendre compte</b><p>Détail et total par magasin, taux de service, valeur à livrer, articles à réapprovisionner.</p></div>
    <div class="carte"><b>5. Consulter en journée</b><p>Un écran en mode texte affiche la fiche stock d'un article, lue par clé dans un fichier indexé.</p></div>
  </div>
</section>

<section>
  <h2>Résultat sur les données d'exemple</h2>
  <div class="chiffres">
    <div><strong>19</strong><span>lignes de commande lues</span></div>
    <div><strong>4</strong><span>lignes rejetées avec motif</span></div>
    <div><strong>4</strong><span>bons de préparation édités</span></div>
    <div><strong>405</strong><span>colis à préparer</span></div>
    <div><strong>96 %</strong><span>taux de service colis</span></div>
    <div><strong>7</strong><span>alertes de réapprovisionnement</span></div>
  </div>
</section>

<section>
  <h2>Ce que montre le code</h2>
  <table>
    <tr><th>Technique</th><th>Pourquoi</th></tr>
    <tr><td>Copybooks (<code class="inline">COPY</code>)</td><td>Un seul descriptif d'enregistrement partagé par tous les programmes.</td></tr>
    <tr><td><code class="inline">SORT</code> avec procédure de sortie</td><td>Trier les commandes par magasin et les traiter au fil du tri.</td></tr>
    <tr><td>Rupture de contrôle</td><td>Entête, détail et total par magasin, comme dans tout état batch.</td></tr>
    <tr><td>Double rupture</td><td>Les bons de préparation : un bon par magasin, un bloc par zone de l'entrepôt, avec des totaux à chaque niveau.</td></tr>
    <tr><td>Table en mémoire et <code class="inline">SEARCH ALL</code></td><td>Recherche dichotomique d'un article. Le programme vérifie que le fichier articles est trié, sinon il s'arrête proprement.</td></tr>
    <tr><td><code class="inline">SCREEN SECTION</code>, <code class="inline">ACCEPT</code> / <code class="inline">DISPLAY</code></td><td>Écran de consultation du stock : textes fixes, zones affichées et un seul champ saisi, dans une boucle de dialogue.</td></tr>
    <tr><td>Fichier indexé, lecture par clé</td><td><code class="inline">READ ... KEY IS</code> pour un article, <code class="inline">START</code> puis <code class="inline">READ NEXT</code> pour le suivant : l'accès qu'aurait un écran sur des fichiers c-tree.</td></tr>
    <tr><td><code class="inline">EVALUATE TRUE</code></td><td>Règles de gestion lisibles : un contrôle, un motif (E01 à E07).</td></tr>
    <tr><td><code class="inline">FILE STATUS</code> et code retour</td><td>0 = OK, 4 = OK avec rejets, 16 = erreur. Chaque étape l'écrit dans un fichier lu par le script : la chaîne s'arrête au-delà de 4.</td></tr>
    <tr><td>Carte paramètre</td><td>La date de traitement arrive par un fichier <code class="inline">OPTIONAL</code>, comme une carte SYSIN, sans variable d'environnement.</td></tr>
    <tr><td>Noms logiques de fichiers</td><td>Les chemins sont fournis à l'exécution, comme les cartes DD d'un JCL.</td></tr>
    <tr><td>COBOL 85 standard</td><td>Les quatre programmes batch compilent avec <code class="inline">cobc -std=cobol85</code>, qui refuse toute extension : pas de <code class="inline">RETURN-CODE</code>, pas de <code class="inline">FUNCTION TRIM</code>. Seule entorse, <code class="inline">LINE SEQUENTIAL</code> pour des fichiers texte, connue de tous les compilateurs. L'écran, lui, est compilé en dialecte ACUCOBOL (<code class="inline">-std=acu</code>), car la <code class="inline">SCREEN SECTION</code> n'est pas dans COBOL 85.</td></tr>
    <tr><td>Configuration isCOBOL</td><td>Chaque étape est lancée par <code class="inline">iscrun -c iscobol.properties</code>. Les fichiers sont résolus par <code class="inline">iscobol.file.env_naming</code> : chaque <code class="inline">ASSIGN TO</code> lit la variable du même nom exportée par le script, comme une carte DD.</td></tr>
    <tr><td>Tests de non-régression</td><td>La chaîne est rejouée et chaque sortie comparée à une référence : la base d'une modernisation sans régression.</td></tr>
  </table>
</section>

<section>
  <h2>Le code ({nb_lignes} lignes de COBOL)</h2>
  {onglets("code", ONGLETS_CODE)}
</section>

<section>
  <h2>Les sorties d'exécution</h2>
  {onglets("sortie", ONGLETS_SORTIES)}
</section>

<section>
  <h2>Un écran texte de consultation du stock</h2>
  <p>En journée, l'opérateur consulte le stock dans un écran en mode texte, le programme <code class="inline">CSDSTOCK</code>, écrit avec la <code class="inline">SCREEN SECTION</code>. Il saisit un code article et l'écran affiche la fiche, lue par clé dans un fichier indexé : stock, seuil, prix, valeur, état et quantité à commander, avec les mêmes règles que le batch. <code class="inline">+</code> passe à l'article suivant, <code class="inline">FIN</code> quitte. Le fichier indexé est rechargé chaque nuit par l'étape 4 de la chaîne, <code class="inline">CSDCHARG</code>.</p>
  {bloc("docs/ecran-stock.txt")}
  <p style="color:var(--doux);font-size:.9rem;margin-top:10px">Copie de l'écran réel, testé avec GnuCOBOL et piloté au clavier dans les tests de non-régression. Pas encore testé avec isCOBOL : sur un serveur AIX, il se lancerait en mode texte avec <code class="inline">iscrun -t</code>, et ses fichiers indexés passeraient sous c-tree avec <code class="inline">iscobol.file.index=ctreej</code>, sans changer le code.</p>
</section>

<section>
  <h2>Une interface web au-dessus du batch</h2>
  <p>La <a href="maquette.html">maquette web</a> montre à quoi pourrait ressembler un écran moderne de l'outil, sans toucher au traitement COBOL : tableau de bord du matin, commandes reçues par magasin avec leur statut, bons de préparation à cocher sur tablette par les opérateurs, stock avec les seuils de réapprovisionnement, et lignes rejetées à corriger. Elle est alimentée par les fichiers réellement produits par le batch.</p>
</section>

<section>
  <h2>Pistes d'évolution</h2>
  <ul>
    <li><b>Priorité entre magasins</b> : aujourd'hui le stock est servi dans l'ordre du tri. Une rupture pourrait être répartie au prorata des demandes : c'est une règle à définir avec le métier.</li>
    <li><b>Parcours de prélèvement</b> : suivre l'ordre réel des allées et des emplacements, ou éditer des bons par zone plutôt que par magasin, selon l'organisation des équipes.</li>
    <li><b>Produits frais</b> : gestion des lots et des DLC (premier périmé, premier sorti).</li>
    <li><b>Prochaine étape : lire les fichiers en SQL via ODBC, comme le permet isCOBOL avec c-tree.</b> c-treeRTG ajoute un serveur SQL au-dessus des fichiers indexés COBOL : les programmes ne changent pas, et un tableur, un outil de reporting ou la maquette web lisent les mêmes données par ODBC ou JDBC.</li>
    <li><b>Modernisation progressive avec isCOBOL</b> : l'export CSV ouvre déjà les données sans toucher au batch. isCOBOL permet ensuite le SQL embarqué (JDBC) vers une base relationnelle, l'appel de classes Java depuis le COBOL et des écrans graphiques ou web, avec les tests de non-régression comme filet de sécurité.</li>
  </ul>
</section>

<section>
  <h2>GnuCOBOL et isCOBOL</h2>
  <table>
    <tr><th></th><th>GnuCOBOL</th><th>isCOBOL (Veryant)</th></tr>
    <tr><td>Licence</td><td>Libre et gratuit.</td><td>Commercial, licence payante (version d'essai sur demande).</td></tr>
    <tr><td>Compilation</td><td>COBOL traduit en C, puis exécutable natif.</td><td>COBOL compilé en classes Java, exécuté sur la JVM par <code class="inline">iscrun</code>.</td></tr>
    <tr><td>Code COBOL 85</td><td>Compilé tel quel.</td><td>Compilé tel quel : les mêmes sources servent aux deux.</td></tr>
    <tr><td>Ce qu'il ajoute</td><td>Compatibilité avec les dialectes IBM et Micro Focus.</td><td>Appel de classes Java, écrans graphiques et web, SQL embarqué, fichiers c-tree lisibles en SQL via ODBC.</td></tr>
  </table>
</section>

<section>
  <h2>Lancer la démo</h2>
<pre><code>make build-gnucobol   # GnuCOBOL : cobc -x -std=cobol85
./run.sh              # CSDPREP, CSDBONS, CSDEXPRT, puis CSDCHARG
./ecran.sh            # écran de consultation du stock
make test             # tests de non-régression et contrôle COBOL 85</code></pre>
  <p style="color:var(--doux);font-size:.9rem">Avec une licence isCOBOL, <code class="inline">make build</code> compile les classes Java (<code class="inline">iscc</code>) et <code class="inline">./run.sh</code> lance la chaîne avec <code class="inline">iscrun</code>. Veryant propose une version d'essai avec licence temporaire.</p>
</section>

</main>
<footer>Projet de Maulde Regnier · décembre 2026 · Réalisé avec l'aide d'une IA</footer>
<script>
document.querySelectorAll('.onglet').forEach(function (b) {{
  b.addEventListener('click', function () {{
    var g = b.dataset.groupe;
    document.querySelectorAll('[data-groupe="' + g + '"]').forEach(function (e) {{ e.classList.remove('actif'); }});
    b.classList.add('actif');
    document.getElementById(b.dataset.cible).classList.add('actif');
  }});
}});
</script>
</body>
</html>
"""

(RACINE / "docs").mkdir(exist_ok=True)
(RACINE / "docs" / "index.html").write_text(PAGE, encoding="utf-8")
print("docs/index.html genere")
