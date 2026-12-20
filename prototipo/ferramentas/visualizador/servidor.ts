// Visualizador de modelos GLB das criaturas (fora do jogo). Serve a página e os .glb de prototipo/modelos.
//   bun prototipo/ferramentas/visualizador/servidor.ts        -> http://localhost:5180
//   PORTA=5200 bun prototipo/ferramentas/visualizador/servidor.ts
//   PORTA=8000 HOST=0.0.0.0 bun prototipo/ferramentas/visualizador/servidor.ts   (acesso pelo domínio do WSL)
// A página recarrega o modelo sozinha quando o .glb muda (depois de rodar o gerador de novo).
import { readdir, stat } from "node:fs/promises";
import { join, relative, resolve, sep } from "node:path";

const AQUI = import.meta.dir;
const MODELOS = resolve(AQUI, "..", "..", "modelos");
const PODERES = resolve(AQUI, "..", "..", "dados", "poderes");
const PORTA =Number(process.env.PORTA ?? 5180);

type Modelo = { caminho: string; nome: string; modificado: number; bytes: number };

/** Lista todos os .glb abaixo de prototipo/modelos. */
async function listar(pasta: string): Promise<Modelo[]> {
  const saida: Modelo[] = [];
  for (const item of await readdir(pasta, { withFileTypes: true })) {
    const inteiro = join(pasta, item.name);
    if (item.isDirectory()) {
      saida.push(...(await listar(inteiro)));
    } else if (item.name.toLowerCase().endsWith(".glb")) {
      const info = await stat(inteiro);
      saida.push({
        caminho: relative(MODELOS, inteiro).split(sep).join("/"),
        nome: item.name.replace(/\.glb$/i, ""),
        modificado: info.mtimeMs,
        bytes: info.size,
      });
    }
  }
  return saida.sort((a, b) => a.nome.localeCompare(b.nome, "pt-BR"));
}

/** Clipes próprios de habilidade: { criatura: { clipe_001: "Nome da habilidade" } }, lidos de dados/poderes/*.tres. */
async function habilidades(): Promise<Record<string, Record<string, string>>> {
  const saida: Record<string, Record<string, string>> = {};
  for (const arquivo of await readdir(PODERES)) {
    if (!arquivo.endsWith(".tres")) continue;
    const texto = await Bun.file(join(PODERES, arquivo)).text();
    const clipe = texto.match(/^clipe = &"([^"]+)"/m)?.[1];
    const origem = texto.match(/^origem = &"([^"]+)"/m)?.[1];
    const nome = texto.match(/^nome = "([^"]+)"/m)?.[1];
    if (clipe && origem && nome) (saida[origem] ??= {})[clipe] = nome;
  }
  return saida;
}

const servidor = Bun.serve({
  port: PORTA,
  // HOST=0.0.0.0 quando o acesso vem de um proxy fora do Windows (ex.: domínio pelo WSL); padrão só local.
  hostname: process.env.HOST ?? "127.0.0.1",
  async fetch(pedido) {
    const url = new URL(pedido.url);
    if (url.pathname === "/") {
      return new Response(Bun.file(join(AQUI, "index.html")), { headers: { "Cache-Control": "no-store" } });
    }
    if (url.pathname === "/api/modelos") {
      return Response.json(await listar(MODELOS), { headers: { "Cache-Control": "no-store" } });
    }
    if (url.pathname === "/api/habilidades") {
      return Response.json(await habilidades(), { headers: { "Cache-Control": "no-store" } });
    }
    if (url.pathname.startsWith("/modelos/")) {
      // Só arquivos .glb de dentro da pasta de modelos (nada de "../").
      const alvo = resolve(MODELOS, decodeURIComponent(url.pathname.slice("/modelos/".length)));
      if (!alvo.startsWith(MODELOS + sep) || !alvo.toLowerCase().endsWith(".glb")) {
        return new Response("Caminho não permitido", { status: 403 });
      }
      const arquivo = Bun.file(alvo);
      if (!(await arquivo.exists())) {
        return new Response("Modelo não encontrado", { status: 404 });
      }
      return new Response(arquivo, { headers: { "Content-Type": "model/gltf-binary", "Cache-Control": "no-store" } });
    }
    return new Response("Não encontrado", { status: 404 });
  },
});

console.log(`Visualizador de modelos: http://localhost:${servidor.port}  (modelos em ${MODELOS})`);
