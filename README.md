<div align="center">
  <h1>JustJump</h1>
  <p><b>Parle, il clique. Écoute permanente avec bouton Muet.</b><br><b>Talk, it clicks. Always-on Live listening with a Mute toggle.</b></p>
  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14+">
    <img src="https://img.shields.io/badge/Lang-FR%20%7C%20EN-2ea44f" alt="FR | EN">
    <img src="https://img.shields.io/badge/Live-Always--on-orange" alt="Always-on Live">
    <img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT">
  </p>
</div>

---

## Français

**JustJump** est un assistant vocal et d'écran pour macOS pensé pour être **ultra simple** :

- **Écoute en direct permanente (Live)** — démarre automatiquement dès la connexion. **Aucun push-to-talk.**
- **Bouton Muet + 1 raccourci** — appuie une fois sur `⌃Space` (personnalisable) pour couper ou réactiver le micro.
- **Exécution directe** — mode Contrôle actif par défaut : tu parles, il agit. `Esc Esc` arrête toujours tout instantanément.
- **Interface épurée** — un popover minimal et **2 onglets de réglages** :
  - **Connexions** : cerveau local, fournisseur & modèle, moteur Live (`Gemini Live` / `OpenAI Realtime`), connexion **ChatGPT Plan**, clés API dans le Trousseau macOS, micro et autorisations macOS.
  - **Général** : sélecteur de langue (**Français / English**), raccourci Muet/Actif, arrêt d'urgence `Esc Esc`, sécurité, mode d'exécution et lancement au démarrage.

### Installation (macOS 14+ Apple silicon)

Prérequis : Command Line Tools (`xcode-select --install`) et Python 3.11+ (ou `uv`).

```bash
git clone https://github.com/fabburst/JustJump && cd JustJump
make app
open app/build/Freefall.app
```

### Autorisations macOS

Dans **Réglages Système > Confidentialité et sécurité**, autorise l'application pour :
1. **Enregistrement de l'écran et de l'audio système** *(puis Quitter et rouvrir)*
2. **Accessibilité** *(pour cliquer et taper)*
3. **Microphone**

### Comptes & clés API

| Fournisseur | Abonnement | Clé API |
| :--- | :--- | :--- |
| **ChatGPT (OpenAI)** | Oui (`codex login`) | Optionnelle (`OPENAI_API_KEY`) |
| **Gemini / Live** | Non | `GEMINI_API_KEY` |
| **Claude (Anthropic)** | Non (conditions Anthropic) | `ANTHROPIC_API_KEY` |

---

## English

**JustJump** is a minimal voice and screen assistant for macOS built around one idea: **keep it simple**.

- **Always-on Live listening** — starts automatically on connect. **No push-to-talk.**
- **Mute button + 1 shortcut** — press `⌃Space` once (customizable) to mute or unmute the microphone.
- **Direct execution** — Drive mode is enabled by default: speak, it acts. Press `Esc Esc` anytime to stop everything.
- **Minimal UI** — clean menu-bar popover and **2 Settings tabs**:
  - **Connections**: local brain, provider & model, Live engine (`Gemini Live` / `OpenAI Realtime`), **ChatGPT Plan** sign-in, API keys in macOS Keychain, microphone, and macOS permissions.
  - **General**: language toggle (**Français / English**), Mute/Unmute shortcut, `Esc Esc` emergency stop, safety, execution mode, and launch at login.

### Install (macOS 14+ Apple silicon)

Requirements: Command Line Tools (`xcode-select --install`) and Python 3.11+ (or `uv`).

```bash
git clone https://github.com/fabburst/JustJump && cd JustJump
make app
open app/build/Freefall.app
```

### macOS permissions

In **System Settings > Privacy & Security**, grant access for:
1. **Screen & System Audio Recording** *(then Quit & Reopen)*
2. **Accessibility** *(to click and type)*
3. **Microphone**

### Accounts & API keys

| Provider | Subscription | API key |
| :--- | :--- | :--- |
| **ChatGPT (OpenAI)** | Yes (`codex login`) | Optional (`OPENAI_API_KEY`) |
| **Gemini / Live** | No | `GEMINI_API_KEY` |
| **Claude (Anthropic)** | No (Anthropic terms) | `ANTHROPIC_API_KEY` |

---

<p align="center"><sub>MIT License — see <a href="LICENSE">LICENSE</a>. Forked from <a href="https://github.com/walidboulanouar/freefall">freefall</a>.</sub></p>
