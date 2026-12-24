# Writing a style

One file, `app/src/main/assets/shaders/styles/<id>.glsl` (id = `StyleId` in lower case). Everything about the style is in it. Lines
that begin with `//@` divide it; `//@kind name key=value key="several words"`. `#RRGGBB` anywhere in the code is a linear colour.
`python scripts/check-shaders.py <id>` compiles it as the engine does; `reload` after pushing it to the app's `files/dev/shaders/styles`
shows it without a build. `candy.glsl` is the model.

## The top of the file

```
//@style name="Candy" tagline="…" base=#… accent=#… ink=#… light=0 [panel edge dim onaccent halo] font=<system family> weight=900 tracking=0.01 caps=0 italic=0 round=1
//@type set=geo|block|didone|pen|segment|pixel pen= thin= nib= condense= taper= ends=round|flat|square stroke=0|1 track= gap= lead= slant=
        change=roll|melt|pop|flip|drop|write|cut seconds=0.28 slam=1 tiny=#… rim=#… leave=<way>|own leaving=<s> pieces=4x5 jag=1
//@pad shape=round|pill|cut|hex|pixel|blob|super|own radius= gap= margin= sink= wide= flat= spring= damping= label=0.40 hop=1 shadow= blur= drop= [set pen ends …]
//@post exposure bloom threshold knee radius vignette grain saturation contrast shake bend wave=#… light width
//@sound … //@touch …        (docs/SOUND.md)
```

`gap margin sink blur drop shake` are dp; `radius label` shares of half the key's height / its height; `light=1` for bright styles.
`tiny`/`rim`: paint of figures below 17 dp, which get no material. Ways to leave: `fall pop spiral melt float blow shatter(pieces) dash
crumble(pieces) stay(=the fragment shader does it)`.

## Sections

| | |
|---|---|
| `//@common` | code for every section (not the values of `//@frame`: figures, shadows and sprites have no such values) |
| `//@frame` | `type name = value;`, one a line: worked out once per frame, for back, main and keys |
| `//@bake NAME size=screen\|WxH scale= format=srgb\|rgba8\|r8\|rg8\|hdr\|rgba16f out=2 mips=1 wrap=repeat tile=` | a texture made once: a whole `void main()` that writes `o`; read as `b_NAME`. At most four textures |
| `//@back scale=0.25 every=1 mips=1 history=1` | `vec4 back(vec2 P)`, read as `uBack` |
| `//@main lively=1` | `vec3 world(vec2 P)`; `lively`: flickers or lights up by itself |
| `//@move` | `void keyMove(int i, inout vec2 at, inout vec2 grow)` in the keys' vertex shader |
| `//@keys cache=0 glow=1 label=own` | `vec4 key(Key k)`. `cache=0`: it moves at rest too (dear!); `glow=1`: it gives light |
| `//@digits reach=0.12 halo=0.3` | `vec4 digit(Digit k)`, and `vec4 halo(Digit k)` underneath (only figures above 28 dp, not while they turn) |
| `//@leave` | `void leave(inout Leave l)` for `leave=own` |
| `//@sprites NAME count= verts=4 layer=back\|scene\|stage\|front blend=over\|add\|multiply\|none when=always\|boom\|clear\|party\|tap\|charge life=<s> fixed=1` | then `//@vert` (`void main()`, `place(P)`, `corner()`, `GONE`, `VARY`) and `//@frag` (`vec4 sprite()`) |

What every shader knows: `lib/frame.glsl` (the block, `Key`, `Digit`, `shove`, `ringLight`, `boomOf`, `ground`, `beside`); tools:
`lib/core.glsl`. Lengths are screen px, y up; `fill(d)` turns a distance in px into coverage at any scale. Colours are linear HDR,
premultiplied: 1.5 is white on the screen, more glows. A particle of `=` belongs to ring `gl_InstanceID & 7`, so that quick presses do not
cut each other off; `boomOf(slot)` makes it random.

## Rules

- The new number can be read half a second after `=`; effects play around and behind it (`layer=stage` lies under the figures).
- The number has a calm backing of its own. Figures 7:1, signs 4.5:1 against the pixels right around them: `scripts/contrast.py`.
- No two styles share both a key shape and an `=` effect. No brand names, logos or look-alikes.
- Flashes ask first: `uFlash.x` is what the engine allows just now. Anything else that lights up a large field is limited anyway.
- Fast on the Moto: bake what stands still; loops, noise and `atan` belong in bakes or in small sprites, not in `//@main`; positions and
  palettes in `//@frame`; no arrays filled inside functions; about 300 simple operations a pixel is all there is for the whole frame.
