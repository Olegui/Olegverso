// Gera um pacote de áudios (um addon à parte) a partir de uma pasta de sons.
// Uso: node tools/pack.mjs "<pasta dos áudios>" "<nome da guilda>"   (precisa de ffmpeg no PATH)
// "Pessoa - Frase.mp3" vira o som "Frase" no grupo "Pessoa". A pasta original só é lida.
import { execFile, execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { availableParallelism } from "node:os";
import { dirname, extname, join, parse } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const run = promisify(execFile); // falha (rejeita) se o programa sair com erro

const AUDIO = new Set([".mp3", ".wav", ".ogg", ".m4a", ".flac"]);
const LOUDNESS = -16; // LUFS: todos os áudios saem com o mesmo volume
const QUIET = -23.2; // dB: cópia baixa de cada áudio ("_baixo"), para a metade de baixo da barra de volume
const MAX_GAIN = 20; // dB: um áudio quase mudo não vira só chiado

const [source, guild] = process.argv.slice(2);
if (!source || !guild) throw new Error('Uso: node tools/pack.mjs "<pasta dos áudios>" "<nome da guilda>"');

const slug = (text) => text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
	.replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
const lua = (text) => `"${text.replace(/[\\"]/g, "\\$&")}"`;

const packId = slug(guild);
if (!packId) throw new Error("O nome da guilda precisa ter letras ou números");
const files = readdirSync(source, { withFileTypes: true })
	.filter((entry) => entry.isFile() && AUDIO.has(extname(entry.name).toLowerCase()))
	.map((entry) => entry.name);
if (!files.length) throw new Error(`Nenhum áudio em ${source}`);

const wanted = `Olegverso_${packId.replace(/-/g, "_")}`;
// Uma pasta que já existe mantém as maiúsculas que tem.
const folder = readdirSync(join(dirname(fileURLToPath(import.meta.url)), "..", "..")).find((name) => name.toLowerCase() === wanted.toLowerCase()) ?? wanted;
// O pacote mora ao lado do addon, no repositório dele: só Pack.lua, ids.json e Sounds são gerados de novo.
const out = join(dirname(fileURLToPath(import.meta.url)), "..", "..", folder);
// Conteúdo do áudio -> id: renomear o arquivo muda só o nome na tela. Favoritos, automáticos e quem tem o pacote antigo seguem valendo.
const idsFile = join(out, "ids.json");
const ids = existsSync(idsFile) ? JSON.parse(readFileSync(idsFile, "utf8")) : {};

const sounds = files.map((file) => {
	const name = parse(file).name.normalize("NFC").trim();
	const cut = name.match(/^(.+?)\s+-\s+(.+)$/);
	const hash = createHash("sha1").update(readFileSync(join(source, file))).digest("hex");
	return { file, id: (ids[hash] ??= slug(name)), name, group: cut?.[1], title: cut?.[2] ?? name };
});

// O id viaja entre os jogadores, então vem do primeiro nome do arquivo e não pode repetir.
const seen = new Map();
for (const sound of sounds) {
	if (!sound.id) throw new Error(`Nome sem letras nem números: ${sound.file}`);
	if (seen.has(sound.id)) throw new Error(`Áudios iguais ou com nomes parecidos demais, tire ou renomeie um: "${seen.get(sound.id)}" e "${sound.file}"`);
	seen.set(sound.id, sound.file);
}

// Quem só tem um áudio fica em "Outros", para a lista não virar só títulos.
const perGroup = new Map();
for (const { group } of sounds) perGroup.set(group, (perGroup.get(group) ?? 0) + 1);
for (const sound of sounds) {
	if (!sound.group || perGroup.get(sound.group) < 2) {
		sound.group = "Outros";
		sound.title = sound.name;
	}
}
const last = (sound) => (sound.group === "Outros" ? 1 : 0);
sounds.sort((a, b) => last(a) - last(b) || a.group.localeCompare(b.group, "pt") || a.title.localeCompare(b.title, "pt"));

rmSync(join(out, "Sounds"), { recursive: true, force: true });
mkdirSync(join(out, "Sounds"), { recursive: true });

async function convert(sound) {
	const input = join(source, sound.file);
	const target = join(out, "Sounds", `${sound.id}.ogg`);
	const measured = await run("ffmpeg", ["-hide_banner", "-nostats", "-i", input, "-af", "ebur128", "-f", "null", "-"]);
	const loudness = Number(measured.stderr.match(/Integrated loudness:\s+I:\s+(-?[\d.]+) LUFS/)?.[1]);
	// -70 é o "não deu para medir" do ffmpeg (áudio curto demais ou mudo).
	const gain = loudness > -70 ? Math.min(LOUDNESS - loudness, MAX_GAIN) : 0;
	const output = (filter, path) => ["-vn", "-map_metadata", "-1",
		"-af", `volume=${gain.toFixed(1)}dB,alimiter=limit=0.89:level=false${filter}`,
		"-ar", "44100", "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", path];
	await run("ffmpeg", ["-v", "error", "-y", "-i", input, ...output("", target),
		...output(`,volume=${QUIET}dB,aresample=out_chlayout=mono:rematrix_maxval=1`, join(out, "Sounds", `${sound.id}_baixo.ogg`))]);
	sound.seconds = Number((await run("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", target])).stdout);
	if (!(sound.seconds > 0)) throw new Error(`Áudio vazio: ${sound.file}`);
}

// Metade dos núcleos, para o computador continuar usável.
const queue = [...sounds];
await Promise.all(Array.from({ length: Math.max(1, availableParallelism() >> 1) }, async () => {
	while (queue.length) await convert(queue.shift());
}));

const toc = join(out, `${folder}.toc`);
if (!existsSync(toc)) writeFileSync(toc, [
	"## Interface: 16001",
	`## Title: Olegverso: ${guild}`,
	`## Notes: ${guild} sound pack for Olegverso.`,
	`## Notes-ptBR: Pacote de áudios ${guild} para o Olegverso.`,
	"## Version: 1.0.0",
	"## Author: Oleg (assantech.com.br)",
	"## Category: Assan",
	"## IconTexture: Interface\\AddOns\\Olegverso\\Art\\Icon.tga",
	"## Dependencies: Olegverso",
	"",
	"Pack.lua",
	"",
].join("\n"));
// Novo: não estava no Pack.lua da última versão publicada (tag). As notas do addon mostram esses com um botão de ouvir.
const git = (...args) => execFileSync("git", ["-C", out, ...args], { encoding: "utf8" });
const tag = existsSync(join(out, ".git")) && git("tag", "--sort=-v:refname").split("\n")[0].trim();
const old = tag ? new Set([...git("show", `${tag}:Pack.lua`).matchAll(/^ {2}\{ "([^"]+)"/gm)].map((row) => row[1])) : null;
const fresh = old ? sounds.filter((sound) => !old.has(sound.id)) : [];

writeFileSync(idsFile, `${JSON.stringify(ids, null, "\t")}\n`);
writeFileSync(join(out, "Pack.lua"), [
	"-- Gerado por tools/pack.mjs. Não edite: mude a pasta dos áudios e gere de novo.",
	`Olegverso.RegisterPack(${lua(packId)}, ${lua(guild)}, ${lua(`Interface\\AddOns\\${folder}\\Sounds\\`)}, {`,
	...sounds.map((s) => `  { ${lua(s.id)}, ${lua(s.group)}, ${lua(s.title)}, ${s.seconds.toFixed(1)}${fresh.includes(s) ? ", true" : ""} },`),
	"}, true)",
	"",
].join("\n"));
console.log(`${folder}: ${sounds.length} áudios, ${fresh.length} novos${tag ? ` desde a ${tag}` : ""}`);
for (const sound of fresh) console.log(`- ${sound.name}`); // para as notas do release
