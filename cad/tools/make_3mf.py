"""Write an ElegooSlicer/OrcaSlicer project-style 3MF with per-object settings and modifier parts.

Format mirrors ElegooSlicer's own resources/handy_models/Elegoo_stringhell.3mf: inline mesh objects,
one component object per printable object, Metadata/model_settings.config holding per-object keys and
part subtypes. Without a project_settings.config the slicer keeps the user's presets but says "old version, loading
geometry only" (per-object settings still survive). Pass a slicer-saved project_settings.config via extra_files to
load the whole project silently.

Usage: plate(objects, out_path) where objects = [dict(name, mesh, xy, settings={}, modifiers=[(subtype, mesh)])]
mesh is a trimesh in plate orientation (z >= 0); xy is the bed position of the mesh's bbox centre.
"""
import io, zipfile, datetime
import numpy as np

APP = "BambuStudio-1.1.2"   # same generator tag as Elegoo's shipped sample -> parsed as a slicer project


def _mesh_xml(oid, m, paint=None):
    """paint: optional bool array per face -> paint_supports="4" (enforce), as the slicer writes painted supports."""
    v = "\n".join(f'     <vertex x="{x:.5f}" y="{y:.5f}" z="{z:.5f}"/>' for x, y, z in m.vertices)
    t = "\n".join((f'     <triangle v1="{a}" v2="{b}" v3="{c}" paint_supports="4"/>' if (paint is not None and paint[i])
                    else f'     <triangle v1="{a}" v2="{b}" v3="{c}"/>') for i, (a, b, c) in enumerate(m.faces))
    return (f'  <object id="{oid}" type="model">\n   <mesh>\n    <vertices>\n{v}\n    </vertices>\n'
            f'    <triangles>\n{t}\n    </triangles>\n   </mesh>\n  </object>\n')


def plate(objects, out_path, app=APP, extra_files=None):
    """extra_files: {archive_path: bytes} e.g. a project_settings.config saved by the slicer (then the slicer loads the whole project)."""
    res, build, cfg_objs, plate_inst, assemble = [], [], [], [], []
    nid = 1
    for k, o in enumerate(objects):
        m = o["mesh"]
        lo, hi = m.bounds
        ctr = (lo + hi) / 2
        off = -ctr                                   # parts stored centred on the origin (Bambu convention)
        # modifiers: (subtype, mesh) or (subtype, mesh, {per-part settings, e.g. "extruder": "3", "name": ...})
        parts = [("normal_part", o["name"], m, o.get("part_settings", {}))] + \
                [(md[0], (md[2] if len(md) > 2 else {}).get("name", f'{o["name"]}_{md[0]}'), md[1],
                  md[2] if len(md) > 2 else {}) for md in o.get("modifiers", [])]
        part_ids = []
        for i, (st, pname, pm, pst) in enumerate(parts):
            pm = pm.copy(); pm.apply_translation(off)
            res.append(_mesh_xml(nid, pm, o.get("paint") if i == 0 else None)); part_ids.append((nid, st, pname, pst)); nid += 1
        aid = nid; nid += 1
        comps = "\n".join(f'    <component objectid="{pid}" transform="1 0 0 0 1 0 0 0 1 0 0 0"/>' for pid, _, _, _ in part_ids)
        res.append(f'  <object id="{aid}" type="model">\n   <components>\n{comps}\n   </components>\n  </object>\n')
        tx, ty, tz = o["xy"][0], o["xy"][1], ctr[2]
        build.append(f'  <item objectid="{aid}" transform="1 0 0 0 1 0 0 0 1 {tx:.4f} {ty:.4f} {tz:.4f}" printable="1"/>')
        meta = list({"name": o["name"], "extruder": "1", **o.get("settings", {})}.items())
        s = f'  <object id="{aid}">\n' + "".join(f'    <metadata key="{a}" value="{b}"/>\n' for a, b in meta)
        for pid, st, pname, pst in part_ids:
            s += (f'    <part id="{pid}" subtype="{st}">\n      <metadata key="name" value="{pname}"/>\n'
                  f'      <metadata key="matrix" value="1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1"/>\n'
                  + "".join(f'      <metadata key="{a}" value="{b}"/>\n' for a, b in pst.items() if a != "name") +
                  f'      <mesh_stat edges_fixed="0" degenerate_facets="0" facets_removed="0" facets_reversed="0" backwards_edges="0"/>\n'
                  f'    </part>\n')
        cfg_objs.append(s + '  </object>\n')
        plate_inst.append(f'    <model_instance>\n      <metadata key="object_id" value="{aid}"/>\n'
                          f'      <metadata key="instance_id" value="0"/>\n      <metadata key="identify_id" value="{100 + k}"/>\n    </model_instance>\n')
        assemble.append(f'   <assemble_item object_id="{aid}" instance_id="0" transform="1 0 0 0 1 0 0 0 1 {tx:.4f} {ty:.4f} {tz:.4f}" offset="0 0 0" />\n')

    today = datetime.date.today().isoformat()
    model = ('<?xml version="1.0" encoding="UTF-8"?>\n<model unit="millimeter" xml:lang="en-US" '
             'xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02" xmlns:BambuStudio="http://schemas.bambulab.com/package/2021">\n'
             f' <metadata name="Application">{app}</metadata>\n <metadata name="BambuStudio:3mfVersion">1</metadata>\n'
             f' <metadata name="CreationDate">{today}</metadata>\n <metadata name="ModificationDate">{today}</metadata>\n'
             ' <resources>\n' + "".join(res) + ' </resources>\n <build>\n' + "\n".join(build) + '\n </build>\n</model>\n')
    cfg = ('<?xml version="1.0" encoding="UTF-8"?>\n<config>\n' + "".join(cfg_objs) +
           '  <plate>\n    <metadata key="plater_id" value="1"/>\n    <metadata key="plater_name" value=""/>\n'
           '    <metadata key="locked" value="false"/>\n' + "".join(plate_inst) + '  </plate>\n'
           '  <assemble>\n' + "".join(assemble) + '  </assemble>\n</config>\n')
    ctypes = ('<?xml version="1.0" encoding="UTF-8"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\n'
              ' <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\n'
              ' <Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>\n'
              ' <Default Extension="png" ContentType="image/png"/>\n <Default Extension="gcode" ContentType="text/x.gcode"/>\n</Types>\n')
    rels = ('<?xml version="1.0" encoding="UTF-8"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n'
            ' <Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>\n'
            '</Relationships>\n')
    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", ctypes)
        z.writestr("_rels/.rels", rels)
        z.writestr("3D/3dmodel.model", model)
        z.writestr("Metadata/model_settings.config", cfg)
        for k, v in (extra_files or {}).items():
            if k == "Metadata/project_settings.config":
                v = _bump_cc2(v)
            z.writestr(k, v)


def _bump_cc2(raw):
    """CC2 projects only: add cfs.NOZZLE_BUMP to every slot's nozzle temps (wrong-model hotend reads 25 C high)."""
    import json
    from cfs import NOZZLE_BUMP
    c = json.loads(raw)
    if NOZZLE_BUMP and "Centauri Carbon 2" in str(c.get("printer_settings_id", "")):
        for k in ("nozzle_temperature", "nozzle_temperature_initial_layer"):
            c[k] = [str(int(t) + NOZZLE_BUMP) for t in c[k]]
        return json.dumps(c, indent=4).encode()
    return raw
