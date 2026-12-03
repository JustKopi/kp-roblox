import json, sys

src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src, encoding='utf-8'))


def lua(v, ind=0):
    pad = '\t' * ind
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        if isinstance(v, float) and v.is_integer():
            return str(int(v))
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        if all(isinstance(x, (int, float)) for x in v):
            return '{ ' + ', '.join(lua(x) for x in v) + ' }'
        return '{\n' + ''.join(pad + '\t' + lua(x, ind + 1) + ',\n' for x in v) + pad + '}'
    if isinstance(v, dict):
        out = '{\n'
        for k, x in v.items():
            out += pad + '\t' + k + ' = ' + lua(x, ind + 1) + ',\n'
        return out + pad + '}'
    raise TypeError(v)


def fx(w):
    e = w.get('SpecialEffects', {})
    return {
        'Projectiles': e.get('ProjectilesPerShot', 1),
        'BurstInterval': e.get('BurstIntervalSeconds', 0),
        'Gravity': e.get('GravityStudsPerSecondSquared', 0),
        'Splash': e.get('SplashRadius', 0),
        'SplashEdge': e.get('SplashEdgeDamageMultiplier', 1),
        'SlowPercent': e.get('SlowPercent', 0),
        'SlowSeconds': e.get('SlowSeconds', 0),
        'Freeze': e.get('FreezeSeconds', 0),
        'Pierce': e.get('PierceCount', 0),
        'Charge': e.get('ChargeSeconds', 0),
        'HomingRange': e.get('HomingAcquireRange', 0),
        'HomingCone': e.get('HomingConeDegrees', 0),
        'HomingTurn': e.get('HomingTurnDegreesPerSecond', 0),
    }


def parts(w):
    out = []
    for p in w.get('Parts', []):
        out.append({
            'Name': p['Name'],
            'Shape': 'WedgePart' if p['Shape'] == 'Wedge' else p['Shape'],
            'Size': p['Size'],
            'RGB': p['RGB'],
            'Material': p.get('Material', 'SmoothPlastic'),
            'Offset': p['Offset'],
            'Rotation': p['Rotation'],
        })
    return out


weapons = []
for w in d['Weapons']:
    row = {
        'Id': w['Id'], 'Name': w['Name'], 'Description': w['Description'], 'Role': w['Role'],
        'Damage': w['Damage'], 'Cooldown': w['CooldownSeconds'], 'Speed': w['ProjectileSpeed'], 'Range': w['Range'],
        'Price': w['Price'], 'RequiredBiome': w['RequiredBiome'], 'RequiredLevel': w['RequiredLevel'],
        'DPS': w['BaseDPS'],
    }
    row.update(fx(w))
    row['Color'] = w['ProjectileVisual']['RGB']
    row['Size'] = w['ProjectileVisual']['DiameterStuds']
    row['Parts'] = parts(w)
    weapons.append(row)

snow = [{'Id': 'SnowFluff', 'Name': 'Snow Fluff', 'Description': 'Plain fluffy snow. Free forever.', 'Mult': 1, 'Price': 0,
         'RequiredBiome': 1, 'RequiredLevel': 1, 'Color': [238, 247, 255]}]
specials = []
for a in d['AmmoUpgrades']:
    if a['Type'] == 'AmmoUpgrade':
        snow.append({'Id': a['Id'], 'Name': a['Name'], 'Description': a['Description'], 'Mult': a['DamageMultiplier'],
                     'Price': a['Price'], 'RequiredBiome': a['RequiredBiome'], 'RequiredLevel': a['RequiredLevel'],
                     'Color': a['ProjectileVisual']['RGB']})
    else:
        row = {'Id': a['Id'], 'Name': a['Name'], 'Description': a['Description'], 'Damage': a['Damage'],
               'Cooldown': a['CooldownSeconds'], 'Speed': a['ProjectileSpeed'], 'Range': a['Range'], 'Price': a['Price'],
               'RequiredBiome': a['RequiredBiome'], 'RequiredLevel': a['RequiredLevel'], 'Lock': a.get('MainLockSeconds', 0.6)}
        row.update(fx(a))
        row['Color'] = a['ProjectileVisual']['RGB']
        row['Size'] = a['ProjectileVisual']['DiameterStuds']
        specials.append(row)

R = d['Rules']
rules = {k: R[k] for k in ['BossSlowCapPercent', 'BossSlowMaxSeconds', 'MinionSlowCapPercent', 'MinionFreezeMaxSeconds',
                           'MinionFreezeImmunitySeconds', 'MaxProjectilesPerPlayer', 'MaxProjectilesPerServer',
                           'SharedAttackLockSeconds', 'ShopMaxDistance', 'ProjectileMaxLifetimeSeconds', 'DirectHitRadius',
                           'MainDamageSanityCapPerProjectile']}
mig = {'LauncherTierToWeapon': [d['LegacyMigration']['LauncherTierToWeaponId'][str(i)] for i in range(1, 5)]}

out = '--!nonstrict\n'
out += '-- GameConfig.Weapons – havas fegyverek, hógolyó-receptek, dobható eszközök (design/WEAPONS.md, weapons.json).\n'
out += '-- Generálva a design/weapons.json-ból (python design/gen_weapons.py design/weapons.json <ez a fájl>); a számokat itt is lehet hangolni.\n'
out += '-- Cooldown: lövéssorozat-kezdéstől a következőig; Charge: töltési idő a lövés előtt (a ciklus = Charge + Cooldown).\n'
out += 'local W = {\n'
out += '\tRules = ' + lua(rules, 1) + ',\n'
out += '\tMigration = ' + lua(mig, 1) + ',\n'
out += '\tWeapons = ' + lua(weapons, 1) + ',\n'
out += '\tSnowballs = ' + lua(snow, 1) + ',\n'
out += '\tSpecials = ' + lua(specials, 1) + ',\n'
out += '}\n\n'
out += '''-- gyors keresés Id alapján
W.ById = {}
for _, list in ipairs({ W.Weapons, W.Snowballs, W.Specials }) do
	for i, row in ipairs(list) do
		row.Index = i
		W.ById[row.Id] = row
	end
end

-- egy-célpontos DPS (recepttel): Damage * Projectiles * Mult / (Charge + Cooldown)
function W.DPS(weapon, snowball)
	local mult = snowball and snowball.Mult or 1
	return weapon.Damage * weapon.Projectiles * mult / (weapon.Charge + weapon.Cooldown)
end

return W
'''
open(dst, 'w', encoding='utf-8').write(out)
print(len(weapons), len(snow), len(specials))
