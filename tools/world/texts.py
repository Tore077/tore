"""atlas/world.js ішіндегі мәтін ғана өзгерсе: world.json сөздерін жаңартады, жер мен қаланы қайта жасамайды."""
from common import *
def main():
    f = DATA / "world.json"; d = json.loads(f.read_text()); w = world(); T = {p["id"]: p for p in w["PLACES"]}
    for p in d["places"]: q = T[p["id"]]; p.update(n=q["n"], x=q["x"], k=q.get("k"))
    d["regions"] = {k: dict(n=v["name"], trait=v["trait"], text=v["text"]) for k, v in w["REGIONS"].items()}; d["creatures"], d["times"], d["friends"] = w["CREATURES"], w["TIMES"], w["FRIENDS"]
    f.write_text(json.dumps(d, ensure_ascii=False, separators=(",", ":"))); say("мәтін жаңарды")
if __name__ == "__main__": main()
