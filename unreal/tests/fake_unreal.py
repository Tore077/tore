"""Unreal 5.6 Python API сипаттамасынан (unreal-stub) жалған `unreal` модулін жасайды.
Скрипт жоқ функцияны, қасиетті, аргументті қолданса, бірден қате береді."""
import re, sys, types, json, struct, pathlib
BUILTIN = {"str", "int", "float", "bool", "bytes", "None", "object"}
class Api:
    def __init__(self, path):
        self.lines = open(path, encoding="utf8").read().split("\n"); self.at = {}; self.fn = {}; self.memo = {}
        for i, l in enumerate(self.lines):
            m = re.match(r"class (\w+)\(([^)]*)\)", l)
            if m: self.at[m[1]] = (i, m[2].split(",")[0].strip())
            m = re.match(r"def (\w+)\((.*)\) -> (.*):", l)
            if m: self.fn[m[1]] = (m[2], m[3])
    def info(self, c):
        if c in self.memo: return self.memo[c]
        i, base = self.at[c]; j = i + 1; meth, props, edit, enum = {}, {}, set(), set(); static = False; doc = 0
        while j < len(self.lines) and not re.match(r"(class|def) ", self.lines[j]):
            l = self.lines[j]
            m = re.match(r"    def (\w+)\((.*)\) -> (.*):", l)
            if m:
                if "@property" in self.lines[j - 1]: props[m[1]] = m[3]
                elif ".setter" not in self.lines[j - 1]: meth[m[1]] = (m[2], m[3])
            m = re.match(r"    - ``(\w+)``", l)
            if m: edit.add(m[1])
            m = re.match(r"    ([A-Z][A-Z0-9_]*): (\w+) = ", l)
            if m: enum.add(m[1])
            j += 1
        up = self.info(base) if base in self.at and base != c else ({}, {}, set(), set())
        r = ({**up[0], **meth}, {**up[1], **props}, edit | up[2], enum); self.memo[c] = r; return r
def split_args(s):
    out, d, cur = [], 0, ""
    for ch in s:
        d += ch in "[(" ; d -= ch in "])"
        if ch == "," and d == 0: out.append(cur.strip()); cur = ""
        else: cur += ch
    return [x for x in out + [cur.strip()] if x]
def check(where, sig, a, k):
    ps = [p for p in split_args(sig) if p.split(":")[0].strip() not in ("self", "cls")]; names = [p.split(":")[0].split("=")[0].strip() for p in ps]; need = [n for n, p in zip(names, ps) if "=" not in p]
    if len(a) > len(names): raise TypeError(f"{where}: артық аргумент {len(a)} > {len(names)}")
    for q in k:
        if q not in names: raise TypeError(f"{where}: {q} деген аргумент жоқ ({names})")
    miss = [n for n in need[len(a):] if n not in k]
    if miss: raise TypeError(f"{where}: аргумент жетпейді {miss}")
    for p, v in list(zip(ps, a)) + [(ps[names.index(q)], v) for q, v in k.items()]:
        t = p.split(":", 1)[1].split("=")[0].strip() if ":" in p else ""
        if t in ("float", "int") and not isinstance(v, (int, float)): raise TypeError(f"{where}: {p} орнына {v!r}")
        if t in ("str", "Name", "Text") and not isinstance(v, str): raise TypeError(f"{where}: {p} орнына {v!r}")
        if t == "bool" and not isinstance(v, bool): raise TypeError(f"{where}: {p} орнына {v!r}")
        if isinstance(v, Obj) and t in API.at and t != "Object" and not isa(v._c, t): raise TypeError(f"{where}: {t} керек еді, {v._c} берілді")
def isa(c, t):
    while c in API.at:
        if c == t: return True
        n = API.at[c][1]
        if n == c: break
        c = n
    return c == t
class Obj:
    def __init__(self, c, **v): object.__setattr__(self, "_c", c); object.__setattr__(self, "_v", v)
    def get_editor_property(self, n):
        meth, props, edit, _ = API.info(self._c)
        if n not in edit and n not in props: raise Exception(f"{self._c}: {n} деген қасиет жоқ")
        if n not in self._v: self._v[n] = default(props.get(n, ""), self, n)
        return self._v[n]
    def set_editor_property(self, n, v):
        meth, props, edit, _ = API.info(self._c)
        if n not in edit and n not in props: raise Exception(f"{self._c}: {n} деген қасиет жоқ")
        self._v[n] = v
    def __getattr__(self, n):
        meth, props, edit, _ = API.info(self._c)
        if n in meth:
            sig, ret = meth[n]
            def call(*a, **k):
                check(f"{self._c}.{n}", sig, a, k); CALLS[f"{self._c}.{n}"] = CALLS.get(f"{self._c}.{n}", 0) + 1
                h = HOOK.get(n); return h(self, *a, **k) if h else default(ret, self, n)
            return call
        if n in props: return self.get_editor_property(n)
        raise AttributeError(f"{self._c}: {n} жоқ")
def default(t, owner=None, n=""):
    t = t.strip()
    if t in ("bool",): return True
    if t in ("int", "float"): return 0.0
    if t in ("str", "Name", "Text"): return ""
    if t.startswith("Array"): return []
    return Obj(t) if t in API.at else None
class Meta(type):
    def __getattr__(cls, n):
        meth, props, edit, enum = API.info(cls.__name__)
        if n in enum: return f"{cls.__name__}.{n}"
        if n in meth: return getattr(Obj(cls.__name__), n)
        raise AttributeError(f"unreal.{cls.__name__}: {n} жоқ")
    def __call__(cls, *a, **k):
        c = cls.__name__; meth = API.info(c)[0]; o = Obj(c)
        if "__init__" in meth:
            sig = meth["__init__"][0]; check(c, sig, a, k); names = [p.split(":")[0].strip() for p in split_args(sig)][1:]
            for q, v in list(zip(names, a)) + list(k.items()): o._v[q] = v
            for p in split_args(sig)[1:]:
                q = p.split(":")[0].strip()
                if q not in o._v and "float" in p: o._v[q] = 0.0
        return o
    def __instancecheck__(cls, o): return isinstance(o, Obj) and isa(o._c, cls.__name__)
CALLS, HOOK = {}, {}; API = None
class Module(types.ModuleType):
    def __getattr__(self, n):
        if n in API.at: c = Meta(n, (), {}); setattr(self, n, c); return c
        if n in API.fn:
            sig, ret = API.fn[n]
            def call(*a, **k):
                check("unreal." + n, sig, a, k); CALLS[n] = CALLS.get(n, 0) + 1; h = HOOK.get(n); return h(*a, **k) if h else default(ret)
            return call
        raise AttributeError("unreal." + n + " жоқ")
def make(path):
    global API
    API = Api(path); return Module("unreal")
