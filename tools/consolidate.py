#!/usr/bin/env python3
"""Build a consolidated version that Fedlex lists but has not published yet.

Fedlex lists a consolidation for every date on which an act changes, but its text
(the XML) appears only shortly before that date. For a date further ahead the
project builds the version itself, from a published consolidation and the act
that changes it, as the Federal Chancellery would:

  amendments  the `mod`s of an amending act (AS), whose quoted paragraphs and items
              replace or are inserted into the articles of the base version
              (matched by their eId: art_32/para_2_bis, art_32/para_1/lbl_c);
  lapse       an amendment limited in time («in Kraft vom 1. Jan. 2024 bis zum
              31. Dez. 2028»): its provisions are removed and the ones it replaced
              are restored from the version before it.

tools/upcoming.json says, per step, which versions are built and how
(`built`). The result goes to .cache/fedlex/<abbrev>[.FRA|.ITA]@<date>.xml, as a
fetched version would, and .cache/fedlex/built.json records which files were built
and from what. `tools/fetch.py --upcoming` asks Fedlex again each time and replaces
a built version once Fedlex publishes the real one.

  python3 -I tools/consolidate.py     (run by tools/fetch.py --upcoming)
"""
import copy, hashlib, json, pathlib, re, sys, urllib.request
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import fetch as f  # noqa: E402

ROOT = f.ROOT
CACHE = f.CACHE
OC = CACHE / "oc"
BUILT = CACHE / "built.json"
AKN = "http://docs.oasis-open.org/legaldocml/ns/akn/3.0"
A = "{" + AKN + "}"
LANGS = ("DEU", "FRA", "ITA")
SUFFIX = {"DEU": "", "FRA": ".FRA", "ITA": ".ITA"}
OC_QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <https://fedlex.data.admin.ch/eli/oc/{eli}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/{lang}> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(STRENDS(STR(?url), ".xml")) }}"""

ET.register_namespace("", AKN)


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def amending_act(eli, lang):
    """The XML of an amending act (AS), fetched once into .cache/fedlex/oc/."""
    OC.mkdir(parents=True, exist_ok=True)
    out = OC / f"{eli.replace('/', '-')}{SUFFIX[lang]}.xml"
    if not out.exists():
        urls = f.sparql(OC_QUERY.format(eli=eli, lang=lang))
        if not urls:
            raise RuntimeError(f"AS {eli}: Fedlex lists no XML in {lang}")
        with urllib.request.urlopen(sorted(urls)[-1], timeout=300) as r:
            out.write_bytes(r.read())
    return out


def version_file(act, version, lang):
    """The cached XML of a version: '' is the one in force (tools/acts.json)."""
    if not version or version == act["version"]:
        return CACHE / f"{act['abbrev']}{SUFFIX[lang]}.xml"
    p = CACHE / f"{act['abbrev']}{SUFFIX[lang]}@{version}.xml"
    if not p.exists():
        f.fetch(act, version=version, lang=lang)
    return p


def index(root):
    """eId → (element, parent)."""
    out = {}
    for parent in root.iter():
        for ch in parent:
            e = ch.get("eId")
            if e:
                out[e] = (ch, parent)
    return out


def order_key(eid_tail):
    """«para_2_bis» → (2, 2): paragraphs and items in their printed order."""
    m = re.match(r"(?:para|lbl|art)_(\d+)?(?:_?([a-z]+))?$", eid_tail)
    latin = ["", "bis", "ter", "quater", "quinquies", "sexies", "septies", "octies", "novies", "decies"]
    if not m:
        return (0, 0, eid_tail)
    num = int(m.group(1)) if m.group(1) else 0
    suf = m.group(2) or ""
    return (num, latin.index(suf) if suf in latin else 50, suf)


def rebase(elem, old, new):
    """Rewrite the eIds of a quoted element from the amending act's (mod_u2/para_1) to the act's (art_32/para_1)."""
    for e in elem.iter():
        if e.get("eId", "").startswith(old):
            e.set("eId", new + e.get("eId")[len(old):])


def place(parent, elem, kind):
    """Insert elem among parent's children of the same kind, in printed order."""
    tail = elem.get("eId").split("/")[-1]
    sibs = [c for c in parent if c.tag == elem.tag]
    after = None
    for c in sibs:
        if order_key(c.get("eId", "").split("/")[-1]) < order_key(tail):
            after = c
    pos = list(parent).index(after) + 1 if after is not None else (
        list(parent).index(sibs[0]) if sibs else len(parent))
    parent.insert(pos, elem)


def article_of(mod):
    """«Art. 32 Abs. 1 Bst. c und 2bis» → art_32; «Art. 41a» → art_41_a."""
    ref = "".join(mod.find(A + "ref").itertext())
    m = re.match(r"\s*(?:Art|art)\.\s*(\d+)\s*(bis|ter|quater|quinquies|sexies|septies|octies|[a-z])?(?![a-z])", ref)
    if not m:
        raise RuntimeError(f"cannot read the article of «{ref}»")
    return "art_" + m.group(1) + ("_" + m.group(2) if m.group(2) else "")


def apply_mod(root, mod):
    """Merge one `mod` of an amending act into the act."""
    ix = index(root)
    art_id = article_of(mod)
    if art_id not in ix:
        raise RuntimeError(f"{art_id} is not in the base version")
    art = ix[art_id][0]
    mod_id = mod.get("eId")
    qs = mod.find(A + "quotedStructure")
    for q in list(qs):
        q = copy.deepcopy(q)
        if q.tag == A + "article":
            raise RuntimeError("whole articles are not handled")
        rebase(q, mod_id, art_id)
        target = ix.get(q.get("eId"))
        items = q.findall(f".//{A}item")
        if target is not None and items and len(items) < len(target[0].findall(f".//{A}item")):
            # Only some items of the paragraph are quoted («Abs. 1 Bst. c»): each replaces
            # or is inserted into the list; the rest of the paragraph stays.
            tix = index(target[0])
            blist = target[0].find(f".//{A}blockList")
            for it in items:
                if it.get("eId") in tix:
                    old, par = tix[it.get("eId")]
                    par[list(par).index(old)] = it
                else:
                    place(blist, it, "item")
        elif target is not None:
            old, par = target
            par[list(par).index(old)] = q
        else:
            place(art, q, q.tag)


def note(root, text):
    """Record in the document's own metadata that this version was built, not published."""
    meta = root.find(f".//{A}meta")
    if meta is not None:
        p = ET.SubElement(meta, A + "proprietary", {"source": "#swisslaw-lean"})
        p.text = text


def build(act, date, spec, lang):
    """Build <abbrev>@<date>.xml in one language from spec; returns (path, sources)."""
    sources = []
    if "amendments" in spec:
        base = version_file(act, spec.get("base", ""), lang)
        tree = ET.parse(base)
        sources.append({"file": base.name, "sha256": sha(base)})
        for am in spec["amendments"]:
            oc = amending_act(am["as"], lang)
            sources.append({"file": f"oc/{oc.name}", "sha256": sha(oc), "as": am["as"], "mods": am["mods"]})
            mods = index(ET.parse(oc).getroot())
            for mid in am["mods"]:
                apply_mod(tree.getroot(), mods[mid][0])
        what = "; ".join(f"AS {am['as']} ({', '.join(am['mods'])})" for am in spec["amendments"])
    elif "lapse" in spec:
        lp = spec["lapse"]
        base = version_file(act, spec.get("base", ""), lang)
        tree = ET.parse(base)
        sources.append({"file": base.name, "sha256": sha(base)})
        root = tree.getroot()
        ix = index(root)
        for eid in lp["remove"]:
            el, par = ix[eid]
            par.remove(el)
        for eid, ver in lp["restore"].items():
            src = version_file(act, ver, lang)
            sources.append({"file": src.name, "sha256": sha(src)})
            old = index(ET.parse(src).getroot())[eid][0]
            el, par = index(root)[eid]
            par[list(par).index(el)] = old
        what = f"the lapse of AS {lp['as']}"
    else:
        raise RuntimeError(f"{act['abbrev']}: nothing to build from")
    note(tree.getroot(), f"Built by tools/consolidate.py for {date} from {base.name} and {what}; "
                         "not published by Fedlex.")
    out = CACHE / f"{act['abbrev']}{SUFFIX[lang]}@{date}.xml"
    tree.write(out, encoding="utf-8", xml_declaration=True)
    return out, sources


def main(only=None):
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    built = json.loads(BUILT.read_text()) if BUILT.exists() else {}
    for step in up["steps"]:
        for ab, spec in step.get("built", {}).items():
            if only is not None and (ab, step["date"]) not in only:
                continue
            for lang in LANGS:
                out, src = build(acts[ab], step["date"], spec, lang)
                built[out.name] = {"date": step["date"], "from": src, "sha256": sha(out)}
                print(f"{ab:10} {step['date']} {lang} built from {', '.join(s['file'] for s in src)}", flush=True)
    BUILT.write_text(json.dumps(built, indent=1) + "\n")


if __name__ == "__main__":
    main()
