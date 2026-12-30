# Ricezione dei risultati delle ricette

Pubblicare `ricevi-esiti.php` in `https://ita.demicons.it/ricette-travaso/` su PHP 8.1 o successivo. Impostare per PHP la variabile `TRAVASO_ESITI_DIR` con il percorso assoluto di una directory privata fuori dalla radice web. Crearla con permessi `0700` e assegnarla all'utente che esegue PHP. Il ricevitore restituisce 503 quando la directory manca, si trova sotto la radice web o ha raggiunto 3.000 invii in attesa.

Attivare `invio-esiti=si` in `ricette/OPZIONI.txt` dopo aver verificato il ricevitore. Rigenerare e pubblicare gli elenchi con il flusso di `0_ricette.sh`. L'opzione si legge dal catalogo delle ricette confermate e il client chiede conferma per ogni invio. La ricerca WineHQ ha un'impostazione indipendente.

Il ricevitore accetta un POST JSON fino a 8 KB e risponde con `{"ricevuto":true}` dopo il salvataggio. Il codice `invio` è creato per ciascun invio. Un nuovo tentativo con lo stesso codice e lo stesso contenuto riceve lo stesso esito. Il file privato contiene il nome del file EXE, il tipo di problema, gli esiti dichiarati, i rimedi, la marca della GPU e le versioni di Travaso e Wine. L'applicazione non registra l'indirizzo IP nel file. I normali log del server web seguono la configurazione dell'hosting.

Per rivedere le segnalazioni, leggere i file JSON dalla directory privata e confrontare gli esiti per EXE, sintomo e rimedio. Solo gli esiti espliciti dell'utente concorrono a `conferme` e `fallite`. Per `schede` si contano le conferme della stessa marca. Verificare le segnalazioni prima di aggiornare i file in `ricette/`, poi archiviare gli invii esaminati. Il ricevitore lascia intatti entrambi i cataloghi pubblici.
