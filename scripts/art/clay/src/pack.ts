import { mkdirSync, writeFileSync } from 'node:fs'

export function pack(name: string, chunks: Record<string, Float32Array | Int32Array | Uint32Array | Uint8Array>, header: { count: number; shapes: number; errors: number[] }) {
  mkdirSync('out', { recursive: true })
  const at: Record<string, [number, number]> = {}
  let size = 0
  const parts: Buffer[] = []
  for (const [key, data] of Object.entries(chunks)) {
    const bytes = Buffer.from(data.buffer, data.byteOffset, data.byteLength)
    at[key] = [size, bytes.length]
    size += bytes.length
    parts.push(bytes)
  }
  writeFileSync(`out/${name}.bin`, Buffer.concat(parts))
  writeFileSync(`out/${name}.json`, JSON.stringify({ ...header, at }))
}
