unit utesti_en;

{ Testi inglesi: ogni riga accoppia il testo italiano del codice alla traduzione. }

{$mode objfpc}{$H+}

interface

type
  TCoppia = record It, En: string; end;

const
  TestiEN: array[0..512] of TCoppia = (
    (It: '» ';
     En: '” '),
    (It: 'Si vede nero o male';
     En: 'It looks black or wrong'),
    (It: 'Non si sente';
     En: 'There''s no sound'),
    (It: 'Caratteri strani';
     En: 'Strange characters'),
    (It: 'È lento o si blocca';
     En: 'It''s slow or freezes'),
    (It: 'Altro...';
     En: 'Something else...'),
    (It: 'Clicca e cerca applicazioni';
     En: 'Click to search for apps'),
    (It: 'Installate';
     En: 'Installed'),
    (It: 'Installate · %d';
     En: 'Installed · %d'),
    (It: 'Opzioni';
     En: 'Options'),
    (It: 'Chiudi: Travaso resta vicino all''orologio';
     En: 'Close: Travaso stays near the clock'),
    (It: 'Nascondi: Travaso resta nella barra in alto';
     En: 'Hide: Travaso stays in the menu bar'),
    (It: 'Mostra il registro degli errori';
     En: 'Show the error log'),
    (It: 'Apri i file .exe con Travaso (doppio clic)';
     En: 'Open .exe files with Travaso (double-click)'),
    (It: 'Apri i file .exe anche dal terminale (chiede la password)';
     En: 'Open .exe files from the terminal too (asks for your password)'),
    (It: 'Avvia Travaso insieme al Mac';
     En: 'Start Travaso with the Mac'),
    (It: 'Avvia Travaso insieme al computer';
     En: 'Start Travaso with the computer'),
    (It: 'Esci da Travaso';
     En: 'Quit Travaso'),
    (It: 'Versione Windows';
     En: 'Windows version'),
    (It: 'Dettagli';
     En: 'Details'),
    (It: 'Apri Travaso';
     En: 'Open Travaso'),
    (It: 'Installa un programma Windows...';
     En: 'Install a Windows program...'),
    (It: 'Installa un programma...';
     En: 'Install a program...'),
    (It: 'Prepara ';
     En: 'Set up '),
    (It: 'Travaso resta qui';
     En: 'Travaso stays here'),
    (It: 'Lo trovi vicino all''orologio, e ti avvisa quando scarichi un programma. Per spegnerlo, scegli Esci dal suo menu.';
     En: 'You''ll find it near the clock, and it lets you know when you download a program. To turn it off, choose Quit from its menu.'),
    (It: 'È arrivato un programma';
     En: 'A program has arrived'),
    (It: 'Prepara con Travaso';
     En: 'Set up with Travaso'),
    (It: 'Prima nessun programma apriva questi file, quindi non posso tornare indietro. Per cambiarlo, dal Finder scegli Ottieni informazioni su un file .exe, poi Apri con.';
     En: 'No program opened these files before, so I can''t go back. To change it, select an .exe file in Finder and choose Get Info, then Open with.'),
    (It: 'Applicazioni installate';
     En: 'Installed applications'),
    (It: 'Non completato';
     En: 'Not finished'),
    (It: 'Apri';
     En: 'Open'),
    (It: 'Riprova';
     En: 'Try again'),
    (It: 'Disinstalla';
     En: 'Uninstall'),
    (It: 'Rimetti nel menu';
     En: 'Put back in menu'),
    (It: 'Valuta Malfunzionamenti';
     En: 'Troubleshoot'),
    (It: 'Lo scarico: %d MB di %d';
     En: 'Downloading: %d MB of %d'),
    (It: 'Lo scarico: %d MB';
     En: 'Downloading: %d MB'),
    (It: 'Lo scarico...';
     En: 'Downloading...'),
    (It: 'Non riesco a leggere il catalogo dei programmi. Controlla la connessione.';
     En: 'I can''t read the program catalogue. Check your connection.'),
    (It: 'Qualcosa non ha funzionato: ';
     En: 'Something went wrong: '),
    (It: 'Annulla';
     En: 'Cancel'),
    (It: 'Cerco «';
     En: 'Searching for “'),
    (It: '»...';
     En: '”...'),
    (It: 'Online, con la sua finestra';
     En: 'Online, in its own window'),
    (It: 'Per Linux';
     En: 'For Linux'),
    (It: ', di ';
     En: ', by '),
    (It: 'Scegli';
     En: 'Choose'),
    (It: 'Per Windows, versione ';
     En: 'For Windows, version '),
    (It: 'Non trovo «';
     En: 'I can''t find “'),
    (It: 'Ho trovato';
     En: 'Here''s what I found'),
    (It: 'Un momento...';
     En: 'One moment...'),
    (It: 'Ce l''hai già.';
     En: 'You already have it.'),
    (It: 'Ti chiederò la password del computer.';
     En: 'I''ll ask for your computer password.'),
    (It: 'Programma per Windows';
     En: 'Windows program'),
    (It: 'Programma per Linux';
     En: 'Linux program'),
    (It: 'Versione ';
     En: 'Version '),
    (It: 'Lo scarico io e controllo che sia quello originale.';
     En: 'I''ll download it and check that it''s the original.'),
    (It: 'Installa';
     En: 'Install'),
    (It: 'Indietro';
     En: 'Back'),
    (It: 'Non riesco a cercare';
     En: 'I can''t search'),
    (It: '» è aperto. Salva, chiudilo, poi riprova.';
     En: '” is open. Save, close it, then try again.'),
    (It: 'Che cosa non va in «';
     En: 'What''s wrong with “'),
    (It: '»?';
     En: '”?'),
    (It: 'Ho riaperto il programma: provalo. Adesso va meglio?';
     En: 'I''ve reopened the program: try it. Is it better now?'),
    (It: 'Sì, tienilo';
     En: 'Yes, keep it'),
    (It: 'Prova altro';
     En: 'Try something else'),
    (It: 'Il programma non si è aperto. Può capitare: di solito basta riprovare.';
     En: 'The program didn''t open. It can happen: trying again is usually enough.'),
    (It: 'Riapro il programma...';
     En: 'Reopening the program...'),
    (It: 'il programma non si è aperto.';
     En: 'the program didn''t open.'),
    (It: 'non è partito, lo riapro...';
     En: 'it didn''t start, opening it again...'),
    (It: 'Chiudo...';
     En: 'Closing...'),
    (It: 'Forza la chiusura';
     En: 'Force quit'),
    (It: 'Chiudo «';
     En: 'Force “'),
    (It: '» con la forza? Quello che non hai salvato va perso.';
     En: '” to quit? Anything you haven''t saved will be lost.'),
    (It: 'No, prova altro';
     En: 'No, try another'),
    (It: 'Si sta aprendo...';
     En: 'Opening...'),
    (It: '» non si è aperto. ';
     En: '” didn''t open. '),
    (It: '» si è aperto con un errore. ';
     En: '” opened with an error. '),
    (It: '; se succede ancora, usa Valuta Malfunzionamenti in Installate';
     En: '; if it happens again, use Troubleshoot under Installed'),
    (It: 'Non trovo più ';
     En: 'I can''t find '),
    (It: ': trascinalo di nuovo qui.';
     En: ' any more: drag it here again.'),
    (It: 'Non riesco a usare il cestino. Elimino «';
     En: 'I can''t use the trash. Delete “'),
    (It: '» per sempre? Non si potrà recuperare.';
     En: '” forever? It can''t be recovered.'),
    (It: 'Elimina per sempre';
     En: 'Delete forever'),
    (It: '» è aperto. Chiudilo, poi riprova.';
     En: '” is open. Close it, then try again.'),
    (It: 'Attenzione: dentro ci sono file che potresti aver salvato tu:';
     En: 'Careful: it contains files you may have saved:'),
    (It: '  e altri %d';
     En: '  and %d more'),
    (It: 'Disinstallo «';
     En: 'Uninstall “'),
    (It: '»? ';
     En: '”? '),
    (It: 'Si apre il suo programma di disinstallazione.';
     En: 'Its own uninstaller will open.'),
    (It: 'I tuoi documenti restano dove sono.';
     En: 'Your documents stay where they are.'),
    (It: 'Esci anche dal tuo accesso.';
     En: 'You''ll also be signed out.'),
    (It: 'Finisce nel cestino.';
     En: 'It goes to the trash.'),
    (It: 'Lo tolgo dal menu; i suoi file restano dove sono.';
     En: 'It leaves the menu; its files stay where they are.'),
    (It: '» risulta ancora installato: lo lascio nell''elenco.';
     En: '” still seems to be installed: I''m leaving it in the list.'),
    (It: 'Non riesco a rimuovere «';
     En: 'I can''t remove “'),
    (It: '». Se è aperto, chiudilo e riprova.';
     En: '”. If it''s open, close it and try again.'),
    (It: '» non è più nel menu, ma è ancora installato.';
     En: '” is no longer in the menu, but it''s still installed.'),
    (It: 'Lascia così';
     En: 'Leave it'),
    (It: 'Hai già la ';
     En: 'You already have '),
    (It: '. La sostituisco con questa copia?';
     En: '. Replace it with this copy?'),
    (It: 'Sostituisco la ';
     En: 'Replace '),
    (It: ' con la ';
     En: ' with '),
    (It: 'Ce l''hai già. La sostituisco con questa copia?';
     En: 'You already have it. Replace it with this copy?'),
    (It: ' Impostazioni e voce di menu restano.';
     En: ' Settings and menu entry are kept.'),
    (It: '» viene dal Microsoft Store e su Linux non si può installare. Cerca sul sito del programma un file .exe o la versione per Linux.';
     En: '” comes from the Microsoft Store and can''t be installed on Linux. Look on the program''s website for an .exe file or the Linux version.'),
    (It: ' (e altri %d file)';
     En: ' (and %d more files)'),
    (It: 'Apri il sito';
     En: 'Open website'),
    (It: 'Sostituisci';
     En: 'Replace'),
    (It: 'Sì, apri';
     En: 'Yes, open'),
    (It: 'Sì, installa';
     En: 'Yes, install'),
    (It: 'No, quello Windows';
     En: 'No, for Windows'),
    (It: 'Va bene, torno indietro e provo altro...';
     En: 'All right, I''ll undo that and try something else...'),
    (It: 'Scaricala da lì. Se è un file .AppImage, trascinalo qui.';
     En: 'Download it from there. If it''s an .AppImage file, drag it here.'),
    (It: 'È pronto. Lo trovi con Spotlight, o dall''icona di Travaso in alto.';
     En: 'It''s ready. Find it with Spotlight, or from the Travaso icon in the menu bar.'),
    (It: 'È pronto. Lo trovi nel menu delle applicazioni.';
     En: 'It''s ready. You''ll find it in the applications menu.'),
    (It: 'Sto ancora preparando il programma. Premi Annulla, poi chiudi.';
     En: 'I''m still setting up the program. Press Cancel, then close.'),
    (It: 'Cerca una soluzione';
     En: 'Look for a solution'),
    (It: 'Lascia stare';
     En: 'Never mind'),
    (It: 'Cartella di rete';
     En: 'Network folder'),
    (It: 'Scrivi il nome e la password che usi per entrare nella cartella «';
     En: 'Enter the name and password you use to open the folder “'),
    (It: '» del server «';
     En: '” on the server “'),
    (It: '». Te li chiedo solo questa volta.';
     En: '”. I''ll only ask this once.'),
    (It: 'Nome utente';
     En: 'User name'),
    (It: 'Sarà il disco ';
     En: 'It will be drive '),
    (It: ':, come sugli altri computer.';
     En: ':, as on the other computers.'),
    (It: 'Per il programma la cartella sarà un disco, con la stessa lettera su tutti i computer. Se in Windows ne usava una precisa, scegli quella.';
     En: 'For the program, the folder will be a drive with the same letter on every computer. If it used a specific letter on Windows, choose that one.'),
    (It: 'Disco';
     En: 'Drive'),
    (It: 'Continua';
     En: 'Continue'),
    (It: 'Apro ';
     En: 'Opening '),
    (It: 'Trascina qui un programma Windows';
     En: 'Drop a Windows program here'),
    (It: 'Trascina qui un programma, o fai clic';
     En: 'Drop a program here, or click'),
    (It: 'Travaso si chiude appena lo vedi';
     En: 'Travaso closes as soon as you see it'),
    (It: 'supporto per i programmi .NET';
     En: 'support for .NET programs'),
    (It: 'Non riesco a copiare il programma: forse manca spazio sul disco.';
     En: 'I can''t copy the program: the disk may be full.'),
    (It: 'Ne metto una copia al sicuro: l''originale non si tocca';
     En: 'Make a safe copy: the original isn''t touched'),
    (It: 'Apro il programma e controllo che parta';
     En: 'Open the program and check that it starts'),
    (It: 'Lo metto nell''elenco dei tuoi programmi';
     En: 'Add it to the list of your programs'),
    (It: 'Lo metto nel menu delle applicazioni';
     En: 'Add it to the applications menu'),
    (It: 'Installo la versione per Linux';
     En: 'Install the Linux version'),
    (It: 'Scarico Wine, che fa funzionare i programmi Windows ';
     En: 'Download Wine, which runs Windows programs '),
    (It: '(185 MB, solo la prima volta)';
     En: '(185 MB, only the first time)'),
    (It: '(240 MB, solo la prima volta)';
     En: '(240 MB, only the first time)'),
    (It: 'Installo Wine (serve la tua password)';
     En: 'Install Wine (needs your password)'),
    (It: 'Uso l''ambiente Windows già pronto';
     En: 'Use the Windows environment that''s already set up'),
    (It: 'Preparo l''ambiente Windows, solo la prima volta';
     En: 'Set up the Windows environment, only the first time'),
    (It: 'Il programma sta sul server «';
     En: 'The program is on the server “'),
    (It: '»: resta lì, così potete usarlo in più persone.';
     En: '”: it stays there, so several people can use it.'),
    (It: 'Uso la cartella di rete «';
     En: 'Use the network folder “'),
    (It: 'Collego la cartella di rete «';
     En: 'Connect the network folder “'),
    (It: '» (serve la tua password)';
     En: '” (needs your password)'),
    (It: 'La cartella del programma è molto grande: resta dov''è, quindi poi non spostarla.';
     En: 'The program''s folder is very large: it stays where it is, so don''t move it later.'),
    (It: 'Manca ';
     En: 'Missing file: '),
    (It: ': di solito sta nella stessa cartella del programma.';
     En: '. It''s usually in the same folder as the program.'),
    (It: 'Aggiungo Microsoft .NET ';
     En: 'Add Microsoft .NET '),
    (It: 'Aggiungo ';
     En: 'Add '),
    (It: 'Aggiungo il supporto per i suoi archivi Access';
     En: 'Add support for its Access databases'),
    (It: 'Aggiungo il .NET di Microsoft: può volerci qualche minuto';
     En: 'Add Microsoft''s .NET: it may take a few minutes'),
    (It: 'Avvio l''installazione: segui le sue finestre';
     En: 'Start the installer: follow its windows'),
    (It: 'scarico... %.0f MB di %.0f';
     En: 'downloading... %.0f MB of %.0f'),
    (It: 'scarico... %.0f MB';
     En: 'downloading... %.0f MB'),
    (It: 'scarico...';
     En: 'downloading...'),
    (It: 'Interrotto.';
     En: 'Stopped.'),
    (It: 'Non riesco a creare la cartella ';
     En: 'I can''t create the folder '),
    (It: 'Per preparare i programmi Windows servono almeno 4 GB liberi sul disco.';
     En: 'Setting up Windows programs needs at least 4 GB of free disk space.'),
    (It: 'preparo...';
     En: 'setting up...'),
    (It: 'Non riesco a preparare Wine: forse manca spazio sul disco.';
     En: 'I can''t set up Wine: the disk may be full.'),
    (It: 'Non riesco a preparare Wine.';
     En: 'I can''t set up Wine.'),
    (It: 'Wine non è installato. ';
     En: 'Wine isn''t installed. '),
    (It: 'Scaricalo dal sito di Wine';
     En: 'Download it from the Wine website'),
    (It: 'Installalo dal gestore dei programmi';
     En: 'Install it from your software manager'),
    (It: ' e riprova.';
     En: ' and try again.'),
    (It: 'Non sono riuscito a installare Wine.';
     En: 'I couldn''t install Wine.'),
    (It: 'Wine risulta ancora assente.';
     En: 'Wine still seems to be missing.'),
    (It: 'Wine non è riuscito a creare il suo spazio.';
     En: 'Wine couldn''t create its environment.'),
    (It: 'Per scaricare i componenti serve curl oppure wget.';
     En: 'Downloading the components needs curl or wget.'),
    (It: 'Non riesco a scaricare ';
     En: 'I can''t download '),
    (It: '. Controlla la connessione.';
     En: '. Check your connection.'),
    (It: 'Serve il programma «';
     En: 'This needs the program “'),
    (It: '». Installalo dal gestore dei programmi e riprova.';
     En: '”. Install it from your software manager and try again.'),
    (It: 'Il file scaricato per ';
     En: 'The file downloaded for '),
    (It: ' è rovinato: riprova.';
     En: ' is damaged: try again.'),
    (It: 'le ricette';
     En: 'the add-ons'),
    (It: 'scarico e installo...';
     En: 'downloading and installing...'),
    (It: 'Non sono riuscito ad aggiungere ';
     En: 'I couldn''t add '),
    (It: '. Controlla la connessione e riprova.';
     En: '. Check your connection and try again.'),
    (It: 'Non so quale supporto .NET vuole questa versione di Wine.';
     En: 'I don''t know which .NET support this version of Wine needs.'),
    (It: 'Il supporto .NET scaricato è rovinato: riprova.';
     En: 'The downloaded .NET support is damaged: try again.'),
    (It: ' non è valido: riprova.';
     En: ' isn''t valid: try again.'),
    (It: 'installo...';
     En: 'installing...'),
    (It: 'L''installazione di %s non è riuscita (codice %d).';
     En: 'Installing %s failed (code %d).'),
    (It: 'L''installazione è stata chiusa prima della fine.';
     En: 'The installer was closed before it finished.'),
    (It: 'L''installazione è finita, ma non trovo il programma installato.';
     En: 'The installer finished, but I can''t find the installed program.'),
    (It: 'provo a entrare...';
     En: 'trying to sign in...'),
    (It: 'Il server «';
     En: 'The server “'),
    (It: '» non risponde. Controlla che sia acceso, poi riprova.';
     En: '” isn''t responding. Check that it''s on, then try again.'),
    (It: 'Il server non accetta questo nome o questa password, oppure non ti lascia scrivere nella cartella.';
     En: 'The server doesn''t accept this name or password, or doesn''t let you write to the folder.'),
    (It: 'collego la cartella...';
     En: 'connecting the folder...'),
    (It: 'Il server non accetta questo nome o questa password.';
     En: 'The server doesn''t accept this name or password.'),
    (It: '» non accetta il nome o la password.';
     En: '” doesn''t accept the name or password.'),
    (It: 'Non riesco a collegarmi al server «';
     En: 'I can''t connect to the server “'),
    (It: '». Controlla che sia acceso, poi riprova.';
     En: '”. Check that it''s on, then try again.'),
    (It: 'Sul server «';
     En: 'On the server “'),
    (It: '» non trovo la cartella «';
     En: '” I can''t find the folder “'),
    (It: '».';
     En: '”.'),
    (It: 'Senza la tua password non posso collegare la cartella di rete.';
     En: 'I can''t connect the network folder without your password.'),
    (It: 'La cartella di rete non risponde. Riprova tra poco.';
     En: 'The network folder isn''t responding. Try again shortly.'),
    (It: 'Non ritrovo il programma nella cartella di rete.';
     En: 'I can''t find the program in the network folder.'),
    (It: 'La cartella deve chiamarsi disco ';
     En: 'The folder must be drive '),
    (It: ':, ma su questo computer è già di un''altra cartella di rete.';
     En: ':, but on this computer that letter already belongs to another network folder.'),
    (It: 'Si è aperto';
     En: 'It opened'),
    (It: 'Si è aperto.';
     En: 'It opened.'),
    (It: ': «';
     En: ': “'),
    (It: '»';
     En: '”'),
    (It: '«';
     En: '“'),
    (It: 'È partito. È un programma da terminale: non apre finestre.';
     En: 'It started. It''s a terminal program: it doesn''t open windows.'),
    (It: 'aggiungo ';
     En: 'adding '),
    (It: '!A questo programma serve un pezzo di Windows che qui non c''è ancora (';
     En: '!This program needs a part of Windows that isn''t available here yet ('),
    (It: '!Al programma manca il file ';
     En: '!The program is missing the file '),
    (It: '. Di solito sta nella cartella da cui l''hai preso: trascinalo da lì.';
     En: '. It''s usually in the folder you got it from: drag it from there.'),
    (It: 'Il programma si apre ma va in errore, anche con i rimedi che conosco.';
     En: 'The program opens but fails with an error, even with the remedies I know.'),
    (It: 'Il programma non apre nessuna finestra, anche con i rimedi che conosco.';
     En: 'The program doesn''t open any window, even with the remedies I know.'),
    (It: '» è un programma difficile. Posso scaricare 2,5 GB per cercare una soluzione con l''IA? Serve una volta sola e vale anche per i prossimi programmi.';
     En: '” is a tricky program. May I download 2.5 GB to look for a solution with AI? It''s needed only once and also helps with future programs.'),
    (It: 'la ricerca';
     En: 'the search tool'),
    (It: 'controllo...';
     En: 'checking...'),
    (It: 'Non riesco a preparare la ricerca: forse manca spazio sul disco.';
     En: 'I can''t set up the search: the disk may be full.'),
    (It: 'Manca spazio sul disco.';
     En: 'The disk is full.'),
    (It: 'Non sono riuscito ad aggiungere il supporto per gli archivi Access.';
     En: 'I couldn''t add support for Access databases.'),
    (It: 'gli archivi Access';
     En: 'Access databases'),
    (It: 'il supporto per gli archivi Access';
     En: 'support for Access databases'),
    (It: 'scarico e installo, può volerci qualche minuto...';
     En: 'downloading and installing, it may take a few minutes...'),
    (It: 'Non sono riuscito ad aggiungere il .NET di Microsoft. Controlla la connessione e riprova.';
     En: 'I couldn''t add Microsoft''s .NET. Check your connection and try again.'),
    (It: 'provo una soluzione, può volerci qualche minuto';
     En: 'trying a solution, it may take a few minutes'),
    (It: 'provo una soluzione...';
     En: 'trying a solution...'),
    (It: 'cerco una soluzione...';
     En: 'looking for a solution...'),
    (It: ' Rimedio usato: una versione più recente di Wine.';
     En: ' Remedy used: a newer version of Wine.'),
    (It: 'in avvio...';
     En: 'starting...'),
    (It: 'provo dalla sua cartella...';
     En: 'trying from its folder...'),
    (It: 'Usa altri file della sua cartella: non spostarla.';
     En: 'It uses other files in its folder: don''t move it.'),
    (It: 'provo come su Windows 7...';
     En: 'trying as on Windows 7...'),
    (It: 'Rimedio usato: crede di essere su Windows 7.';
     En: 'Remedy used: it thinks it''s on Windows 7.'),
    (It: 'provo come su Windows XP...';
     En: 'trying as on Windows XP...'),
    (It: 'Rimedio usato: crede di essere su Windows XP.';
     En: 'Remedy used: it thinks it''s on Windows XP.'),
    (It: 'provo con una grafica più semplice...';
     En: 'trying simpler graphics...'),
    (It: 'Rimedio usato: grafica semplificata.';
     En: 'Remedy used: simplified graphics.'),
    (It: 'riprovo...';
     En: 'trying again...'),
    (It: 'Rimedio usato: ';
     En: 'Remedy used: '),
    (It: 'Il programma si ferma con questo messaggio: «';
     En: 'The program stops with this message: “'),
    (It: 'Non sono riuscito a far funzionare questo programma.';
     En: 'I couldn''t get this program to work.'),
    (It: 'La versione nuova non parte: ho lasciato quella di prima.';
     En: 'The new version doesn''t start: I kept the previous one.'),
    (It: 'Questo programma si usa dal terminale: non ha una finestra da aprire.';
     En: 'This program is used from the terminal: it has no window to open.'),
    (It: 'Non riesco a installare la versione per Linux. Controlla la connessione, poi riprova.';
     En: 'I can''t install the Linux version. Check your connection, then try again.'),
    (It: 'Senza la password del computer non posso installarlo.';
     En: 'I can''t install it without your computer password.'),
    (It: 'La versione per Linux è installata, ma non si apre.';
     En: 'The Linux version is installed, but it doesn''t open.'),
    (It: 'Preparato con Travaso';
     En: 'Set up with Travaso'),
    (It: 'Caratteri semplici al posto di quelli del sistema';
     En: 'Plain fonts instead of the system''s'),
    (It: 'Caratteri originali di Windows';
     En: 'Original Windows fonts'),
    (It: 'Caselle di testo di Windows';
     En: 'Windows text boxes'),
    (It: 'Disegno delle scritte di Windows (GDI+)';
     En: 'Windows text drawing (GDI+)'),
    (It: 'Grafica veloce con la scheda video (DXVK)';
     En: 'Fast graphics using the video card (DXVK)'),
    (It: 'Grafica Vulkan di Wine';
     En: 'Wine''s Vulkan graphics'),
    (It: 'Grafica semplificata, senza scheda video';
     En: 'Simplified graphics, without the video card'),
    (It: 'Audio diretto (ALSA)';
     En: 'Direct audio (ALSA)'),
    (It: 'Audio del desktop (PulseAudio)';
     En: 'Desktop audio (PulseAudio)'),
    (It: 'Audio dei giochi (XACT)';
     En: 'Game audio (XACT)'),
    (It: 'Lettori audio e video (LAV Filters)';
     En: 'Audio and video players (LAV Filters)'),
    (It: 'Soluzione cercata dall''assistente';
     En: 'Solution found by the assistant'),
    (It: 'Una versione più recente di Wine';
     En: 'A newer version of Wine'),
    (It: 'Si comporta come su Windows 7';
     En: 'Behaves as on Windows 7'),
    (It: 'Non riesco ad aggiungere: ';
     En: 'I can''t add: '),
    (It: 'la grafica';
     En: 'the graphics'),
    (It: 'Non riesco a preparare la grafica.';
     En: 'I can''t set up the graphics.'),
    (It: 'Non riesco a cambiare: ';
     En: 'I can''t change: '),
    (It: 'Ricerca non disponibile.';
     En: 'The search isn''t available.'),
    (It: 'Nessuna soluzione trovata.';
     En: 'No solution found.'),
    (It: 'preparo una copia, così l''originale non cambia...';
     En: 'making a copy, so the original doesn''t change...'),
    (It: 'riapro il programma...';
     En: 'reopening the program...'),
    (It: 'prova il programma: adesso va meglio?';
     En: 'try the program: is it better now?'),
    (It: 'Bene, da ora si apre sempre così.';
     En: 'Good, from now on it always opens this way.'),
    (It: 'Ho finito i rimedi che conosco e nessuno è servito. Il programma è rimasto com''era.';
     En: 'I''ve tried every remedy I know and none helped. The program is just as it was.'),
    (It: 'Ho provato i rimedi che conosco e l''IA, ma nessuno è servito. Il programma è rimasto com''era.';
     En: 'I''ve tried every remedy I know and the AI, but none helped. The program is just as it was.'),
    (It: 'Per cercare anche con l''IA servono 4 GB di memoria e 5 GB di disco liberi.';
     En: 'To search with AI as well, you need 4 GB of free memory and 5 GB of free disk space.'),
    (It: 'Mi sono fermato: il programma è rimasto com''era.';
     En: 'I stopped: the program is just as it was.'),
    (It: 'Travaso non si trova: aprilo una volta, poi riprova.';
     En: 'Travaso can''t be found: open it once, then try again.'),
    (It: 'Disinstalla App Windows';
     En: 'Uninstall Windows App'),
    (It: 'Disinstalla AppImage';
     En: 'Uninstall AppImage'),
    (It: 'Programma Windows preparato con Travaso';
     En: 'Windows program set up with Travaso'),
    (It: 'Avvisa quando arriva un programma in Scaricati';
     En: 'Lets you know when a program arrives in Downloads'),
    (It: 'Installa programmi Windows e AppImage';
     En: 'Installs Windows programs and AppImages'),
    (It: 'non è un programma Windows';
     En: 'isn''t a Windows program'),
    (It: 'è un programma DOS o Windows a 16 bit, troppo vecchio per Wine a 64 bit';
     En: 'is a DOS or 16-bit Windows program, too old for 64-bit Wine'),
    (It: 'il file è danneggiato';
     En: 'is damaged'),
    (It: 'Pacchetto del Microsoft Store';
     En: 'Microsoft Store package'),
    (It: 'Pacchetto di installazione Windows';
     En: 'Windows installer package'),
    (It: 'Programma di installazione';
     En: 'Installer'),
    (It: 'Programma da terminale';
     En: 'Terminal program'),
    (It: 'Programma pronto all''uso';
     En: 'Ready-to-use program'),
    (It: 'File non riconosciuto';
     En: 'Unrecognised file'),
    (It: 'è una cartella: trascina il programma che c''è dentro';
     En: 'is a folder: drag the program inside it'),
    (It: 'non riesco ad aprire il file';
     En: 'can''t be opened'),
    (It: 'è una libreria, non un programma: trascina il file .exe';
     En: 'is a library, not a program: drag the .exe file'),
    (It: 'è fatto per computer ARM: cerca la versione x64';
     En: 'is made for ARM computers: look for the x64 version'),
    (It: 'è fatto per un processore diverso da quello di questo computer';
     En: 'is made for a different processor from this computer''s'),
    (It: 'è un driver di Windows, non un programma';
     En: 'is a Windows driver, not a program'),
    (It: 'è un programma Linux, ma non un AppImage: non so come installarlo';
     En: 'is a Linux program, but not an AppImage: I don''t know how to install it'),
    (It: 'Su Linux WhatsApp si usa online: te lo metto nel menu, con la sua finestra.';
     En: 'On Linux, WhatsApp is used online: I''ll add it to the menu, with its own window.'),
    (It: 'c''è stato un errore, ma il programma è ancora vivo: aspetto...';
     En: 'there was an error, but the program is still running: waiting...'),
    (It: ' Se funziona, chiudi pure l''avviso di errore.';
     En: ' If it works, you can close the error message.'),
    (It: 'Hai già un programma per Linux con questo nome';
     En: 'You already have a Linux program with this name'),
    (It: 'C''è un programma per Linux con questo nome';
     En: 'There''s a Linux program with this name'),
    (It: '. È quello che cerchi?';
     En: '. Is it the one you''re looking for?'),
    (It: 'Ce l''hai già, nella versione per Linux.';
     En: 'You already have it, in the Linux version.'),
    (It: 'La versione per Linux c''è, ma solo sul sito di chi lo fa. Ti apro la pagina?';
     En: 'There''s a Linux version, but only on the maker''s website. Shall I open the page?'),
    (It: 'Esiste la versione per Linux, fatta dagli stessi autori. Installo quella?';
     En: 'There''s a Linux version by the same authors. Shall I install that one?'),
    (It: 'Esiste per Linux, preparato dalla comunità. Installo quello?';
     En: 'It exists for Linux, prepared by the community. Shall I install that one?'),
    (It: ' Ti chiederò la password del computer.';
     En: ' I''ll ask for your computer password.'),
    (It: '» risponde di nuovo';
     En: '” is responding again'),
    (It: 'Se ';
     En: 'If '),
    (It: ' mostra errori, chiudilo e riaprilo.';
     En: ' shows errors, close it and open it again.'),
    (It: '» non risponde';
     En: '” isn''t responding'),
    (It: ' può restare fermo: aspetta che il server torni prima di continuare a lavorare.';
     En: ' may freeze: wait for the server to come back before you go on working.'),
    (It: 'librerie di Visual C++ 6';
     En: 'Visual C++ 6 libraries'),
    (It: 'librerie di Visual C++ 2002';
     En: 'Visual C++ 2002 libraries'),
    (It: 'supporto per Visual Basic 6';
     En: 'Visual Basic 6 support'),
    (It: 'supporto per Visual Basic 4';
     En: 'Visual Basic 4 support'),
    (It: 'controlli di Visual Basic';
     En: 'Visual Basic controls'),
    (It: 'finestre di dialogo di Visual Basic';
     En: 'Visual Basic dialog boxes'),
    (It: 'casella di testo di Visual Basic';
     En: 'Visual Basic text box'),
    (It: 'schede di Visual Basic';
     En: 'Visual Basic tabs'),
    (It: 'tabelle di Visual Basic';
     En: 'Visual Basic tables'),
    (It: 'tabelle avanzate di Visual Basic';
     En: 'advanced Visual Basic tables'),
    (It: 'audio OpenAL';
     En: 'OpenAL audio'),
    (It: 'Buongiorno';
     En: 'Good morning'),
    (It: 'Buon pomeriggio';
     En: 'Good afternoon'),
    (It: 'Buonasera';
     En: 'Good evening'),
    (It: 'Per cercare i programmi serve curl. Installalo dal gestore dei programmi.';
     En: 'Searching for programs needs curl. Install it from your software manager.'),
    (It: 'Non riesco a leggere il catalogo dei programmi.';
     En: 'I can''t read the program catalogue.'),
    (It: 'Il catalogo dei programmi è cambiato: serve un Travaso più nuovo.';
     En: 'The program catalogue has changed: you need a newer Travaso.'),
    (It: '» si distribuisce solo per il Microsoft Store: su Linux non si può installare.';
     En: '” is only available from the Microsoft Store: it can''t be installed on Linux.'),
    (It: '» non ha un installatore adatto a questo computer.';
     En: '” has no installer suitable for this computer.'),
    (It: 'Le informazioni su questo programma non sono quelle previste: per sicurezza mi fermo.';
     En: 'The information about this program isn''t what I expected: I''m stopping to be safe.'),
    (It: 'Per scaricare i programmi serve curl. Installalo dal gestore dei programmi.';
     En: 'Downloading programs needs curl. Install it from your software manager.'),
    (It: 'Non c''è abbastanza spazio sul disco per scaricare «';
     En: 'There isn''t enough disk space to download “'),
    (It: 'Non riesco a scaricare «';
     En: 'I can''t download “'),
    (It: '» dal sito di chi lo pubblica. Riprova più tardi.';
     En: '” from its publisher''s website. Try again later.'),
    (It: 'Il file scaricato non è quello previsto dal catalogo: per sicurezza non lo apro e l''ho tolto.';
     En: 'The downloaded file isn''t the one listed in the catalogue: to be safe, I didn''t open it and removed it.'),
    (It: 'Dentro il file scaricato non trovo il programma.';
     En: 'I can''t find the program inside the downloaded file.'),
    (It: 'Programma';
     En: 'Program'),
    (It: 'Questo programma non è più installato.';
     En: 'This program is no longer installed.'),
    (It: 'Aprilo da Travaso, oppure sposta questa app nel cestino.';
     En: 'Open it from Travaso, or move this app to the trash.'),
    (It: 'Lo chiede il programma Windows.';
     En: 'The Windows program is asking for it.'),
    (It: '» non risponde.';
     En: '” isn''t responding.'),
    (It: 'Controlla che sia acceso e che questo computer sia in rete.';
     En: 'Check that it''s on and that this computer is on the network.'),
    (It: 'Chiudi';
     En: 'Close'),
    (It: 'Come il computer';
     En: 'Same as the computer'),
    (It: 'Scegli il programma';
     En: 'Choose the program'),
    (It: 'Programmi';
     En: 'Programs'),
    (It: 'Tutti i file';
     En: 'All files'),
    (It: 'In CapCut puoi provare a cambiare il formato del progetto (da 16:9 a 9:16 e ritorno) o a spegnere la decodifica hardware in Impostazioni, Prestazione. Può non bastare.';
     En: 'In CapCut you can try changing the project ratio (from 16:9 to 9:16 and back) or turning off hardware decoding in Settings, Performance. It may not be enough.'),
    (It: 'Puoi ancora guardare nelle impostazioni del programma, di solito in Prestazioni o Grafica: spegni l''accelerazione della scheda video (GPU), poi chiudilo e riaprilo.';
     En: 'You can still look in the program''s own settings, usually under Performance or Graphics: turn off graphics card (GPU) acceleration, then close it and open it again.'),
    (It: 'Finestra a parte, con un desktop tutto suo';
     En: 'A separate window, with a desktop of its own'),
    (It: 'CapCut ora sta in una finestra a parte. Se l''anteprima è nera, clicca una volta nell''anteprima e una fuori: il video appare. Per ridimensionare clip, testi e adesivi usa il pannello a destra, non le maniglie.';
     En: 'CapCut now runs in a separate window. If the preview is black, click once in the preview and once outside it: the video appears. To resize clips, text and stickers use the panel on the right, not the handles.'),
    (It: 'Il programma ora sta in una finestra a parte: tutte le sue finestre si aprono lì dentro.';
     En: 'The program now runs in a separate window: all its windows open inside it.'),
    (It: 'Installo Wine, che fa funzionare i programmi Windows su questo computer: serve la tua password.';
     En: 'Installing Wine, which makes Windows programs work on this computer: your password is needed.'),
    (It: 'Prendo Wine, che fa funzionare i programmi Windows su questo computer. Succede solo la prima volta.';
     En: 'Getting Wine, which makes Windows programs work on this computer. This happens only the first time.'),
    (It: 'Uso l''ambiente Windows già pronto, lo stesso degli altri tuoi programmi.';
     En: 'Using the Windows environment that is already set up, the same as your other programs.'),
    (It: 'Creo l''ambiente dove vivranno i tuoi programmi Windows, con le sue cartelle e i suoi caratteri. Succede solo la prima volta.';
     En: 'Creating the environment where your Windows programs will live, with its folders and fonts. This happens only the first time.'),
    (It: 'Faccio una copia del programma e lavoro su quella: il file che mi hai dato non cambia.';
     En: 'Making a copy of the program and working on that: the file you gave me doesn''t change.'),
    (It: 'Collego la cartella di rete dove si trova il programma.';
     En: 'Connecting the network folder where the program is.'),
    (It: 'Aggiungo un pezzo di Windows che serve a questo programma.';
     En: 'Adding a piece of Windows that this program needs.'),
    (It: 'È partita l''installazione del programma: rispondi alle sue finestre. Quando finisce, continuo io.';
     En: 'The program''s own setup has started: answer its windows. When it finishes, I''ll carry on.'),
    (It: 'Apro il programma e guardo se la sua finestra resta aperta. La prima volta può metterci un po''.';
     En: 'Opening the program and checking that its window stays open. The first time may take a while.'),
    (It: 'Aggiungo il programma all''elenco dei tuoi programmi, con la sua icona.';
     En: 'Adding the program to your list of programs, with its icon.'),
    (It: 'Aggiungo il programma al menu delle applicazioni, con la sua icona.';
     En: 'Adding the program to the applications menu, with its icon.'),
    (It: 'Installo la versione per Linux, fatta apposta per questo sistema: può volerci qualche minuto.';
     En: 'Installing the Linux version, made for this system: it may take a few minutes.'),
    (It: 'Aggiungo il sito al menu delle applicazioni, come se fosse un programma.';
     En: 'Adding the website to the applications menu, as if it were a program.'),
    (It: ': è un pezzo di Windows usato da molti programmi.';
     En: ', a piece of Windows that many programs use.'),
    (It: 'L''ho aggiunto: riapro il programma e guardo se adesso parte.';
     En: 'Added: opening the program again to see if it starts now.'),
    (It: 'Aggiungo il motore degli archivi Access: senza, il programma non può leggere i suoi dati.';
     En: 'Adding the Access database engine: without it, the program can''t read its data.'),
    (It: 'Aggiungo il .NET originale di Microsoft, che serve a questo programma. È la parte più lunga: può volerci qualche minuto.';
     En: 'Adding Microsoft''s original .NET, which this program needs. This is the longest part: it may take a few minutes.'),
    (It: 'Wine è scaricato: lo preparo e lo metto al suo posto.';
     En: 'Wine is downloaded: getting it ready and putting it in place.'),
    (It: 'Wine segnala un errore, ma il programma è ancora vivo: gli lascio un po'' di tempo per aprirsi.';
     En: 'Wine reports an error, but the program is still alive: giving it some time to open.'),
    (It: 'Il programma si è chiuso appena aperto: lo riapro, a volte basta questo.';
     En: 'The program closed as soon as it opened: opening it again, sometimes that''s enough.'),
    (It: 'Provo con una versione più recente di Wine, che fa funzionare più programmi. Può volerci qualche minuto.';
     En: 'Trying a newer version of Wine, which makes more programs work. It may take a few minutes.'),
    (It: 'Preparo un ambiente Windows solo per questo programma, con il Wine più recente. Può volerci qualche minuto.';
     En: 'Setting up a Windows environment just for this program, with the newer Wine. It may take a few minutes.'),
    (It: 'Riapro il programma con il Wine più recente e guardo se adesso parte.';
     En: 'Opening the program with the newer Wine to see if it starts now.'),
    (It: 'Apro il programma e leggo gli errori che lascia, per capire che cosa gli manca.';
     En: 'Opening the program and reading the errors it leaves, to find out what it''s missing.'),
    (It: 'L''IA legge gli errori per capire quale pezzo manca. Lavora su questo computer: può metterci qualche minuto.';
     En: 'The AI is reading the errors to find out which piece is missing. It runs on this computer: it may take a few minutes.'),
    (It: '. Può volerci qualche minuto.';
     En: '. It may take a few minutes.'),
    (It: 'Scarico l''IA che cerca le soluzioni: resta su questo computer e serve una volta sola.';
     En: 'Downloading the AI that looks for fixes: it stays on this computer and is needed only once.'),
    (It: 'L''IA è scaricata: controllo che il file sia integro.';
     En: 'The AI is downloaded: checking that the file is intact.'),
    (It: 'le librerie grafiche dei giochi (DirectX 9)';
     En: 'the graphics libraries used by games (DirectX 9)'),
    (It: 'il pezzo di DirectX che prepara gli effetti grafici';
     En: 'the part of DirectX that prepares graphics effects'),
    (It: 'una grafica più veloce, che usa la scheda video';
     En: 'faster graphics that use the graphics card'),
    (It: 'il lettore di file XML di Microsoft';
     En: 'Microsoft''s XML file reader'),
    (It: 'il disegno delle scritte di Windows';
     En: 'Windows text drawing'),
    (It: 'i caratteri originali di Windows';
     En: 'the original Windows fonts'),
    (It: 'le caselle di testo di Windows';
     En: 'Windows text boxes'),
    (It: 'il lettore audio e video di Windows';
     En: 'the Windows audio and video player'),
    (It: 'l''audio dei giochi';
     En: 'game audio'),
    (It: 'il .NET completo di Microsoft';
     En: 'the complete Microsoft .NET'),
    (It: 'le pagine web di Internet Explorer 8';
     En: 'Internet Explorer 8 web pages'),
    (It: 'Il programma non si è aperto: scegli tu se riprovare.';
     En: 'The program didn''t open: it''s up to you whether to try again.'),
    (It: 'Riapro il programma e guardo se la sua finestra resta aperta.';
     En: 'Opening the program again and checking that its window stays open.'),
    (It: 'Da solo non si apre: lo provo nella sua cartella, dove ci sono gli altri suoi file.';
     En: 'It doesn''t open on its own: trying it in its own folder, where its other files are.'),
    (It: 'Non si è ancora aperto. Gli faccio credere di essere su Windows 7: a certi programmi basta questo.';
     En: 'It hasn''t opened yet. Making it believe it''s on Windows 7: for some programs that''s enough.'),
    (It: 'Con Windows 7 non è bastato: provo con Windows XP, adatto ai programmi più vecchi.';
     En: 'Windows 7 wasn''t enough: trying Windows XP, which suits older programs.'),
    (It: 'Provo una grafica più semplice, senza scheda video: aiuta quando la finestra non riesce a comparire.';
     En: 'Trying simpler graphics, without the graphics card: it helps when the window can''t appear.'),
    (It: 'Rimedio %d di %d: %s.';
     En: 'Fix %d of %d: %s.'),
    (It: ' Prima ne faccio una copia, così l''originale non cambia.';
     En: ' First I''m making a copy, so the original doesn''t change.'),
    (It: ' Lo metto sulla copia: può volerci qualche minuto.';
     En: ' Applying it to the copy: it may take a few minutes.'),
    (It: ' Riapro il programma per vedere se cambia qualcosa.';
     En: ' Opening the program again to see if anything changes.'),
    (It: 'Cartella';
     En: 'Folder'),
    (It: 'Apre la cartella dove sta il programma';
     En: 'Opens the folder where the program is'),
    (It: 'Non trovo più questa cartella: ';
     En: 'I can''t find this folder any more: '),
    (It: 'Non riesco ad aprire questa cartella: ';
     En: 'I can''t open this folder: '),
    (It: 'È un programma pesante: lo apro con la scheda video NVIDIA, più veloce.';
     En: 'This is a demanding program: opening it with the NVIDIA graphics card, which is faster.'),
    (It: ' Usa la scheda video NVIDIA.';
     En: ' It uses the NVIDIA graphics card.'),
    (It: 'Con la scheda NVIDIA non si apre: torno alla scheda video normale.';
     En: 'It doesn''t open with the NVIDIA card: going back to the normal graphics card.'),
    (It: 'Scheda video NVIDIA';
     En: 'NVIDIA graphics card'),
    (It: 'Scheda video normale, al posto della NVIDIA';
     En: 'The normal graphics card instead of the NVIDIA one'),
    (It: 'Con la scheda NVIDIA non va: lo riapro con quella normale...';
     En: 'It doesn''t work with the NVIDIA card: opening it with the normal one...'),
    (It: 'Scarico Proton, il Wine fatto per i giochi (775 MB, solo la prima volta)';
     En: 'Download Proton, the Wine made for games (775 MB, first time only)'),
    (It: 'Per preparare i giochi servono almeno 4 GB liberi sul disco.';
     En: 'Preparing games needs at least 4 GB of free disk space.'),
    (It: 'Proton è scaricato: controllo che il file sia integro.';
     En: 'Proton is downloaded: checking that the file is intact.'),
    (It: 'Scarico l''ultimo pezzo: l''ambiente di Steam in cui girano i giochi.';
     En: 'Downloading the last part: the Steam environment games run in.'),
    (It: 'l''ambiente dei giochi';
     En: 'the games environment'),
    (It: 'Proton è scaricato: lo preparo e lo metto al suo posto.';
     En: 'Proton is downloaded: preparing it and putting it in place.'),
    (It: 'Non riesco a preparare Proton: forse manca spazio sul disco.';
     En: 'I can''t prepare Proton: the disk may be full.'),
    (It: '«%s» è un gioco, o serve per i giochi: funziona meglio con Proton, il Wine fatto apposta. Devo scaricare 775 MB e sul disco occupa 2,6 GB. Serve una volta sola e vale anche per i prossimi giochi.';
     En: '“%s” is a game, or is used for games: it works better with Proton, the Wine made for them. I need to download 775 MB, and it takes 2.6 GB of disk space. This is only needed once and also serves future games.'),
    (It: 'Scarica Proton';
     En: 'Download Proton'),
    (It: 'Usa il Wine normale';
     En: 'Use the normal Wine'),
    (It: 'Pacchetto .deb per Linux';
     En: '.deb package for Linux'),
    (It: 'Pacchetto .rpm per Linux';
     En: '.rpm package for Linux'),
    (It: 'Per Linux, da Flathub (Flatpak)';
     En: 'For Linux, from Flathub (Flatpak)'),
    (It: 'Per Linux, dal catalogo di %s (deb)';
     En: 'For Linux, from the %s catalogue (deb)'),
    (It: 'Per Linux, da un file .deb';
     En: 'For Linux, from a .deb file'),
    (It: 'Trascina qui un programma Windows, un''AppImage o un .deb';
     En: 'Drag a Windows program, an AppImage or a .deb here'),
    (It: 'Ce l''hai già. ';
     En: 'You already have it. '),
    (It: 'Controllo il pacchetto...';
     En: 'Checking the package...'),
    (It: 'L''installazione del .deb non è riuscita. Nei Dettagli c''è il motivo.';
     En: 'The .deb could not be installed. The reason is in Details.'),
    (It: 'È installato. Non ha una voce di menu: si usa dal terminale, o serve ad altri programmi.';
     En: 'It''s installed. It has no menu entry: it''s used from the terminal, or by other programs.'),
    (It: ' e altri %d';
     En: ' and %d more'),
    (It: 'Non trovo lo stesso programma nei cataloghi: guarda sul sito di chi lo fa se c''è un .deb per Ubuntu o Debian, un Flatpak o un''AppImage.';
     En: 'I can''t find the same program in the catalogues: check its maker''s website for a .deb for Ubuntu or Debian, a Flatpak or an AppImage.'),
    (It: 'Hai però già «%s»: apro quello?';
     En: 'But you already have “%s”: shall I open it?'),
    (It: 'La versione giusta di «%s» è sul sito di chi lo fa. Ti apro la pagina?';
     En: 'The right version of “%s” is on its maker''s website. Shall I open the page?'),
    (It: 'Su Flathub c''è «%s»';
     En: 'Flathub has “%s”'),
    (It: 'Si può usare online «%s»';
     En: 'You can use “%s” online'),
    (It: 'Nel catalogo di @ c''è «%s»';
     En: 'The @ catalogue has “%s”'),
    (It: ': installo quello?';
     En: ': shall I install that one?'),
    (It: 'I file .deb sono per Debian, Ubuntu, Mint e simili: su %s non si possono installare.';
     En: '.deb files are for Debian, Ubuntu, Mint and similar: they can''t be installed on %s.'),
    (It: 'Questo .deb è rovinato o scaricato a metà: scaricalo di nuovo.';
     En: 'This .deb is damaged or only partly downloaded: download it again.'),
    (It: 'Questo .deb è fatto per un processore diverso da quello di questo computer, quindi non lo installo.';
     En: 'This .deb is made for a different processor from this computer''s, so I won''t install it.'),
    (It: 'Hai già installato proprio questa versione, la %s.';
     En: 'You already have this very version installed, %s.'),
    (It: 'Hai già una versione più nuova, la %s: questo file contiene la %s. Non lo installo.';
     En: 'You already have a newer version, %s: this file contains %s. I won''t install it.'),
    (It: 'Questo .deb viene dal catalogo di un''altra distribuzione, o di un''altra versione di questa: su %s può creare problemi, quindi non lo installo.';
     En: 'This .deb comes from the catalogue of another distribution, or of another version of this one: on %s it can cause problems, so I won''t install it.'),
    (It: 'Nel sistema c''è un''installazione rimasta a metà. Apri il Gestore aggiornamenti, sistemala, poi riprova.';
     En: 'An earlier installation on this system was left unfinished. Open the Update Manager, fix it, then try again.'),
    (It: 'Questo .deb è fatto per un''altra distribuzione, o per un''altra versione di questa: su %s manca quello che gli serve (%s). Non lo installo.';
     En: 'This .deb is made for another distribution, or for another version of this one: %s doesn''t have what it needs (%s). I won''t install it.'),
    (It: 'Ho provato a simulare l''installazione e su %s questo .deb non si può mettere. Non lo installo.';
     En: 'I tried simulating the installation, and this .deb can''t be installed on %s. I won''t install it.'),
    (It: 'Per installare questo .deb il sistema dovrebbe togliere altri pacchetti: %s. Non lo installo.';
     En: 'To install this .deb the system would have to remove other packages: %s. I won''t install it.'),
    (It: 'Aggiorno la versione %s alla %s';
     En: 'I''ll update version %s to %s'),
    (It: 'Versione %s';
     En: 'Version %s'),
    (It: 'Ho simulato l''installazione: si può fare, e non toglie niente.';
     En: 'I simulated the installation: it works, and it removes nothing.'),
    (It: 'Dal catalogo arriva anche quello che gli serve: %s.';
     En: 'What it needs comes from the catalogue too: %s.'),
    (It: 'Non ha una voce di menu: di solito si usa dal terminale o serve ad altri programmi.';
     En: 'It has no menu entry: it''s usually used from the terminal or by other programs.'),
    (It: 'Un .deb può modificare tutto il sistema: installalo solo se ti fidi di chi l''ha fatto. Ti chiederò la password del computer.';
     En: 'A .deb can change the whole system: install it only if you trust whoever made it. I''ll ask for the computer''s password.'),
    (It: 'I file .rpm sono per Fedora, openSUSE e simili, non per %s. Convertirlo può rovinare il sistema, quindi non lo faccio.';
     En: '.rpm files are for Fedora, openSUSE and similar, not for %s. Converting it can damage the system, so I won''t.'),
    (It: 'Proton, il Wine fatto per i giochi';
     En: 'Proton, the Wine made for games'),
    (It: 'Per «%s» posso provare Proton, il Wine fatto per i giochi: a volte va meglio anche con i programmi normali. Devo scaricare 775 MB e sul disco occupa 2,6 GB. Serve una volta sola.';
     En: 'For “%s” I can try Proton, the Wine made for games: sometimes it works better with ordinary programs too. I need to download 775 MB, and it takes 2.6 GB on disk. It''s needed only once.'),
    (It: 'Salta';
     En: 'Skip'),
    (It: 'Proton non è stato scaricato.';
     En: 'Proton wasn''t downloaded.'),
    (It: 'Preparo un ambiente Windows solo per questo programma, con Proton. Può volerci qualche minuto.';
     En: 'I''m preparing a Windows environment just for this program, with Proton. It can take a few minutes.'),
    (It: 'Librerie di Visual C++ 6';
     En: 'Visual C++ 6 libraries'),
    (It: 'Supporto per Visual Basic 6';
     En: 'Visual Basic 6 support'),
    (It: 'Il .NET completo di Microsoft';
     En: 'Microsoft''s complete .NET'),
    (It: 'Lettore di file XML di Microsoft (3)';
     En: 'Microsoft XML file reader (3)'),
    (It: 'Lettore di file XML di Microsoft (6)';
     En: 'Microsoft XML file reader (6)'),
    (It: 'Effetti grafici di DirectX';
     En: 'DirectX graphics effects'),
    (It: 'Pulsanti ed elenchi di Windows';
     En: 'Windows buttons and lists'),
    (It: 'Lettore XML leggero di Windows';
     En: 'Lightweight Windows XML reader'),
    (It: 'Aggiornamenti a pezzi di Windows';
     En: 'Windows patch files'),
    (It: 'Soluzioni trovate sul web da altri utenti';
     En: 'Solutions other users found on the web'),
    (It: 'Posso cercare sul web se altri hanno già risolto? Leggo l''archivio pubblico delle segnalazioni di Wine e mando solo il nome del programma: «%s». Mai i messaggi d''errore, le tue cartelle o il tuo nome. Te lo chiedo una volta sola: poi puoi cambiare idea nelle opzioni.';
     En: 'May I search the web to see if others have already solved this? I read Wine''s public archive of reports and send only the program''s name: “%s”. Never error messages, your folders or your name. I''ll ask only once: you can change your mind later in the options.'),
    (It: 'Cerca';
     En: 'Search'),
    (It: 'No, grazie';
     En: 'No, thanks'),
    (It: 'cerco sul web...';
     En: 'searching the web...'),
    (It: 'Cerco «%s» fra le segnalazioni di altri utenti. Leggo poche pagine e senza fretta: ci vuole circa mezzo minuto.';
     En: 'I''m looking for “%s” in other users'' reports. I read a few pages, unhurriedly: it takes about half a minute.'),
    (It: 'Ho trovato qualcosa: l''IA legge i messaggi e capisce che cosa ha funzionato davvero. Lavora su questo computer.';
     En: 'I found something: the AI reads the messages and works out what really helped. It runs on this computer.'),
    (It: 'Dal web, soluzione %d di %d: %s';
     En: 'From the web, solution %d of %d: %s'),
    (It: 'Ho cercato anche fra le segnalazioni di altri utenti sul web.';
     En: 'I also searched other users'' reports on the web.'),
    (It: 'Cerca le soluzioni anche sul web (manda solo il nome del programma)';
     En: 'Search the web for solutions too (sends only the program''s name)'),
    (It: 'Riconosco gli indirizzi dei programmi su Flathub e AppImageHub. Da un altro sito scarica il file, poi trascinalo qui.';
     En: 'I recognize the addresses of programs on Flathub and AppImageHub. From any other site, download the file, then drag it here.'),
    (It: 'È un programma per Linux: sul Mac non si può installare.';
     En: 'This is a Linux program: it can''t be installed on a Mac.'),
    (It: 'Ti ho aperto la pagina: premi Download e scegli il file AppImage. Appena arriva in Scaricati ti avviso e lo preparo.';
     En: 'I''ve opened the page: press Download and choose the AppImage file. As soon as it lands in Downloads, I''ll offer to set it up.'),
    (It: 'Non riesco ad aprire il browser.';
     En: 'I can''t open the browser.'),
    (It: 'Per i programmi di Flathub serve Flatpak, che su questo computer non c''è. Installalo dal gestore dei programmi.';
     En: 'Programs from Flathub need Flatpak, which isn''t on this computer. Install it from your software manager.'),
    (It: 'Scrivi un nome, o incolla l''indirizzo della pagina di Flathub o AppImageHub';
     En: 'Type a name, or paste the address of a Flathub or AppImageHub page'),
    (It: 'Ce l''hai già';
     En: 'You already have it'),
    (It: 'Aggiorna';
     En: 'Update'),
    (It: ', versione ';
     En: ', version '),
    (It: 'Consigliata.';
     En: 'Recommended.'),
    (It: 'Consigliata';
     En: 'Recommended'),
    (It: 'Altre alternative';
     En: 'Other alternatives'),
    (It: 'Copia nome';
     En: 'Copy name'),
    (It: 'Per Linux, dal catalogo di %s (RPM)';
     En: 'For Linux, from the %s repository (RPM)'),
    (It: 'Ho copiato «%s». Cercalo nel gestore dei pacchetti.';
     En: 'Copied “%s”. Look it up in your package manager.'),
    (It: 'Apri la pagina del programma';
     En: 'Open the application page'),
    (It: 'Scarica';
     En: 'Download'),
    (It: 'Vuoi condividere con Travaso il risultato della prova di «%s»? Inviamo a ita.demicons.it il nome del file, il problema, i rimedi provati, l''esito, la marca della scheda video, il sistema e le versioni di Wine e Travaso.';
     En: 'Share your test results for “%s” with Travaso? We send the file name, problem, fixes tested, their results, graphics card vendor, operating system, and Wine and Travaso versions to ita.demicons.it.'),
    (It: 'Invia';
     En: 'Send'),
    (It: 'Risultati delle ricette inviati.';
     En: 'Recipe results sent.'),
    (It: 'Non sono riuscito a inviare i risultati delle ricette.';
     En: 'Could not send recipe results.'));


implementation

end.
