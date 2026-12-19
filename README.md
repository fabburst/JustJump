<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/freefall-logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/freefall-logo-light.png">
    <img src="assets/freefall-logo-light.png" alt="JustJump" width="320">
  </picture>
</h1>

<p align="center">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT">
  <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Lang-FR%20%7C%20EN-2ea44f" alt="FR | EN">
  <img src="https://img.shields.io/badge/mode-Live%20permanent-orange" alt="Always-on Live">
</p>

<p align="center"><b>Parle, il clique. Écoute permanente avec bouton Muet.<br>Talk, it clicks. Always-on Live listening with a Mute toggle.</b></p>

<p align="center">
  <img src="assets/freefall-hook-talk-small.gif" alt="JustJump in motion" width="420">
</p>

**JustJump** est une version simplifiée et bilingue (**Français / English**) de [Freefall](https://github.com/walidboulanouar/freefall) (licence MIT). Plus de push-to-talk ni de 7 onglets de réglages : l'app écoute en permanence en mode **Live**, exécute directement, et propose un **bouton Muet + 1 raccourci**.

*JustJump is a simplified, bilingual (**French / English**) fork of [Freefall](https://github.com/walidboulanouar/freefall) (MIT License). No push-to-talk and no bloated 7-tab settings: it listens continuously in **Live** mode, acts directly, and gives you a **Mute button + 1 shortcut**.*

---

## Installer / Install

Depuis le code source (macOS 14+ Apple silicon, Command Line Tools `xcode-select --install`, Python 3.11+ ou [uv](https://docs.astral.sh/uv/)) :

```bash
git clone https://github.com/fabburst/JustJump && cd JustJump
make app                      # cerveau Python (.venv) + app/build/Freefall.app
open app/build/Freefall.app
```

---

## Français

### Ce qui change par rapport à Freefall
- **Écoute permanente (Live)** : le mode Live démarre automatiquement dès la connexion. **Aucun push-to-talk.**
- **Bouton Muet + 1 raccourci** : un simple appui sur `⌃Space` (personnalisable) coupe ou réactive le micro instantanément.
- **Exécution directe** : mode `Contrôle` (`drive`) actif par défaut — tu parles, il agit. `Esc Esc` arrête toujours tout immédiatement.
- **Interface épurée** :
  - **Popover minimal** : statut en direct, carte **Live / Muet**, champ texte optionnel, réponse/tâche en cours uniquement si active.
  - **2 onglets de réglages** (au lieu de 7) :
    - **Connexions** : cerveau local, fournisseur & modèle, moteur Live (`Gemini Live` / `OpenAI Realtime`), connexion **ChatGPT Plan**, clés API dans le Trousseau macOS, micro et autorisations macOS.
    - **Général** : langue (**Français / English**), raccourci Muet/Actif, arrêt d'urgence `Esc Esc`, sécurité, mode d'exécution et lancement au démarrage.

### Autorisations macOS (obligatoires)
À accorder à l'app **JustJump / Freefall** dans **Réglages Système > Confidentialité et sécurité** :
1. **Enregistrement de l'écran et de l'audio système** (puis Quitter et rouvrir).
2. **Accessibilité** (pour cliquer / taper).
3. **Microphone**.

### Abonnements vs clés API
- **ChatGPT (OpenAI)** : fonctionne avec ton abonnement via `codex login` (sans clé API).
- **Claude (Anthropic)** : clé `ANTHROPIC_API_KEY` requise (les conditions d'Anthropic interdisent l'usage d'un abonnement dans une app tierce).
- **Gemini / Antigravity** : clé `GEMINI_API_KEY` requise (le flux vocal temps réel `Gemini Live` / `OpenAI Realtime` nécessite une clé API).

---

## English

### What's different from Freefall
- **Always-on Live listening**: Live mode starts automatically when connected. **No push-to-talk.**
- **Mute button + 1 shortcut**: press `⌃Space` once (customizable) to mute or unmute the mic instantly.
- **Direct execution**: `Drive` mode is on by default — speak, it acts. Press `Esc Esc` anytime to stop everything.
- **Clean UI**:
  - **Minimal popover**: live status, **Live / Mute** card, optional text field, answer/task shown only when active.
  - **2 Settings tabs** (instead of 7):
    - **Connections**: local brain, provider & model, Live engine (`Gemini Live` / `OpenAI Realtime`), **ChatGPT Plan** sign-in, API keys in macOS Keychain, microphone, and macOS permissions.
    - **General**: language toggle (**Français / English**), Mute/Unmute shortcut, `Esc Esc` emergency stop, safety, execution mode, and launch at login.

### macOS permissions (required)
Grant to the app in **System Settings > Privacy & Security**:
1. **Screen & System Audio Recording** (then Quit & Reopen).
2. **Accessibility** (to click & type).
3. **Microphone**.

### Subscriptions vs API keys
- **ChatGPT (OpenAI)**: works with your subscription via `codex login` (no API key needed).
- **Claude (Anthropic)**: requires an `ANTHROPIC_API_KEY` (Anthropic's terms do not allow third-party apps to route through a Claude plan).
- **Gemini / Antigravity**: requires a `GEMINI_API_KEY` (`Gemini Live` / `OpenAI Realtime` streaming requires an API key).

## License
MIT — based on [walidboulanouar/freefall](https://github.com/walidboulanouar/freefall). See [LICENSE](LICENSE).
