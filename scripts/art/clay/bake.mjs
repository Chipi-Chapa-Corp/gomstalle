import { build } from 'esbuild'
const [entry, ...names] = process.argv.slice(2)
const { outputFiles } = await build({ entryPoints: [`src/${entry}.ts`], bundle: true, platform: 'node', format: 'esm', write: false, target: 'es2022' })
const { bake } = await import(`data:text/javascript;base64,${Buffer.from(outputFiles[0].text).toString('base64')}`)
await bake(names)
