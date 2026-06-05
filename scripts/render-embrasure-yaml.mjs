import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, resolve } from "node:path";

const root = resolve(dirname(new URL(import.meta.url).pathname), "..");

async function readEnv() {
  const raw = await readFile(resolve(root, ".env"), "utf8").catch(() => "");
  const values = {};
  for (const line of raw.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#") || !trimmed.includes("=")) continue;
    const [key, ...rest] = trimmed.split("=");
    values[key.trim()] = rest.join("=").trim().replace(/^["']|["']$/g, "");
  }
  return values;
}

function required(values, key) {
  const value = values[key] || process.env[key] || "";
  if (!value.trim()) throw new Error(`Missing ${key}. Add it to .env or the environment.`);
  return value.trim();
}

function optional(values, key, fallback = "") {
  return (values[key] || process.env[key] || fallback).trim();
}

function render(template, values) {
  return template.replace(/\{\{([A-Z0-9_]+)\}\}/g, (_, key) => {
    if (!(key in values)) throw new Error(`Template variable ${key} is not defined.`);
    return values[key];
  });
}

const env = await readEnv();
const values = {
  EMBRASURE_WORKSPACE_ID: required(env, "EMBRASURE_WORKSPACE_ID"),
  EMBRASURE_CONNECTOR_ID: required(env, "EMBRASURE_CONNECTOR_ID"),
  EMBRASURE_PROJECT_ID: optional(env, "EMBRASURE_PROJECT_ID"),
  PROJECT_ID_BLOCK: optional(env, "EMBRASURE_PROJECT_ID")
    ? `  id: ${optional(env, "EMBRASURE_PROJECT_ID")}`
    : "  # id: proj_replace_after_import",
  GITHUB_REPOSITORY_URL: required(env, "GITHUB_REPOSITORY_URL"),
  GITHUB_BRANCH: optional(env, "GITHUB_BRANCH", "main"),
  DATABRICKS_CATALOG: optional(env, "DATABRICKS_CATALOG", "main"),
  RAW_SCHEMA: optional(env, "RAW_SCHEMA", "embrasure_lab_raw"),
  DBT_SCHEMA: optional(env, "DBT_SCHEMA", "embrasure_lab_dbt"),
};

await mkdir(resolve(root, ".generated", "embrasure"), { recursive: true });

for (const [templateName, outputName] of [
  ["dbt-pipeline.yaml.tmpl", "dbt-pipeline.yaml"],
  ["hourly-revenue-pipeline.yaml.tmpl", "hourly-revenue-pipeline.yaml"],
  ["airport-corridor-pipeline.yaml.tmpl", "airport-corridor-pipeline.yaml"],
]) {
  const template = await readFile(resolve(root, "embrasure", "templates", templateName), "utf8");
  const output = render(template, values);
  await writeFile(resolve(root, ".generated", "embrasure", outputName), output);
  console.log(`wrote .generated/embrasure/${outputName}`);
}
