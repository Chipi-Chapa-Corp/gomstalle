import { build } from 'esbuild'
import { rmSync } from 'node:fs'
import { resolve } from 'node:path'
const [entry, ...names] = process.argv.slice(2)
const outfile = resolve('out', `${[entry, ...names].join('-')}.mjs`)
await build({ entryPoints: [`src/${entry}.ts`], bundle: true, platform: 'node', format: 'esm', packages: 'external', outfile, target: 'es2022' })
const { bake } = await import(outfile)
rmSync(outfile)
await bake(names)
