#!/usr/bin/env node
/**
 * Links the Neovim config in this repo to where Neovim and Vim look for it.
 *
 *   configs/.config/nvim  ->  Linux/macOS: $XDG_CONFIG_HOME/nvim (default ~/.config/nvim)
 *                             Windows:     %LOCALAPPDATA%\nvim
 *   configs/.vimrc        ->  ~/.vimrc (all OSs)
 *
 * `configs/init.vim` is deliberately not linked: Neovim loads init.lua over init.vim
 * and warns when both exist. Link it by hand if you ever drop init.lua.
 *
 * Usage: node scripts/setup_neovim.js [--dry-run]
 *
 * Existing targets that are not already the right link are moved to
 * `<name>.bak-<timestamp>`, never deleted.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const isWindows = process.platform === 'win32';
const dryRun = process.argv.includes('--dry-run');
const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const home = os.homedir();

/** Neovim's config dir for the current OS. */
function nvimConfigDir() {
  if (isWindows) {
    return path.join(process.env.LOCALAPPDATA || path.join(home, 'AppData', 'Local'), 'nvim');
  }
  return path.join(process.env.XDG_CONFIG_HOME || path.join(home, '.config'), 'nvim');
}

const links = [
  { source: path.join(repoRoot, 'configs', '.config', 'nvim'), target: nvimConfigDir(), isDir: true },
  { source: path.join(repoRoot, 'configs', '.vimrc'), target: path.join(home, '.vimrc'), isDir: false },
];

/** True when `target` is a symlink/junction that already resolves to `source`. */
function isLinkedTo(target, source) {
  try {
    return fs.realpathSync(target) === fs.realpathSync(source);
  } catch {
    return false;
  }
}

/** Moves whatever is at `target` aside so the link can take its place. */
function backup(target) {
  const backupPath = `${target}.bak-${new Date().toISOString().replace(/[:.]/g, '-')}`;
  console.log(`  backup: ${target} -> ${backupPath}`);
  if (!dryRun) fs.renameSync(target, backupPath);
}

/**
 * Creates the link. Directories use junctions on Windows (no admin or Developer Mode needed).
 * File symlinks on Windows need that privilege, so fall back to a hard link.
 */
function createLink({ source, target, isDir }) {
  fs.mkdirSync(path.dirname(target), { recursive: true });
  if (isDir) {
    fs.symlinkSync(source, target, isWindows ? 'junction' : 'dir');
    return;
  }
  try {
    fs.symlinkSync(source, target, 'file');
  } catch (err) {
    if (!isWindows || err.code !== 'EPERM') throw err;
    console.warn('  no symlink privilege; using a hard link (re-run this script if git replaces the file)');
    fs.linkSync(source, target);
  }
}

let failed = false;
for (const link of links) {
  console.log(`${link.target}`);
  if (!fs.existsSync(link.source)) {
    console.error(`  error: source missing: ${link.source}`);
    failed = true;
    continue;
  }
  if (isLinkedTo(link.target, link.source)) {
    console.log('  already linked');
    continue;
  }
  try {
    if (fs.lstatSync(link.target, { throwIfNoEntry: false })) backup(link.target);
    console.log(`  link: ${link.source}`);
    if (!dryRun) createLink(link);
  } catch (err) {
    console.error(`  error: ${err.message}`);
    failed = true;
  }
}

if (dryRun) console.log('\nDry run: nothing was changed.');
process.exit(failed ? 1 : 0);
