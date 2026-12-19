extends Node
## DateiBus (Autoload) – Signale rund um Speicherstände.
##
## Namensregel:
##   ..._gedrückt   = der Nutzer möchte etwas (Anfrage)
##   ..._geloescht / ..._umbenannt = der SaveManager hat es erledigt (Rückmeldung)
##
## Wer lädt, entscheidet jede App selbst: sie hört auf speicherstand_laden_gedrückt
## und prüft mit SaveManager.app_aus_pfad(), ob der Pfad zu ihr gehört.

# --- Anfragen (aus den Popups) ---
@warning_ignore("unused_signal")
signal speicherstand_laden_gedrückt(voller_pfad: String)
@warning_ignore("unused_signal")
signal speicherstand_loeschen_gedrückt(voller_pfad: String)
@warning_ignore("unused_signal")
signal speicherstand_umbenennen_gedrückt(voller_pfad: String, neuer_name: String)

# --- Rückmeldungen (vom SaveManager) ---
@warning_ignore("unused_signal")
signal speicherstand_geloescht()
@warning_ignore("unused_signal")
signal speicherstand_umbenannt()
