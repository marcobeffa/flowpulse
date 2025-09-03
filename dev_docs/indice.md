- Gestione dei brand flowpulse centrale e puoi creare i progetti e l'altro api a cui puoi attaccare app oppure fare in modo che l'app sia già quella - collegare 


- aggiornare gli list_items:
    brand: 0,
    project: 1,
    role: 2,
    role_cycle: 3,
    step: 4,
    servizi_eventi: # se ci sono dei servizi da 
    prodotti: # se ci sono dei prodotti da comprare
    sheets: 
    itemsheets:
    questionaire: 5,# insieme di corsi o sezioni
    question: 6,
    answer: 7, # domanda con opzioni (figli)
    course: 8,          # contenitore di capitoli
    chapter: 1,         # sottosezione di un corso
    content: 0,         # contenuto semplice
    link:

Io pensavo di mettere solo 
- rails g scaffold Certificate list_item:references user:references emesso_by_user_id:integer serial:string certificate_type:string emesso_at:datetime revoked_at:datetime  role:integer 

- rails g scaffold Program name:string description:text list_item:references certificate:references user:references

- rails g scaffold Event program:references list_item:references. issue_by_id? me l'hai suggerito ma non capisco

- rails g scaffold Ticket event:references list_item:integer user:references


- Sistemare i tipi link 

- bisogna aggiungere gli utenti rails g authentication

bisogna aggiungere l'user all'items

- aggiungere visibilità agli item? 
  - privato 
  - ruolo?
  - iscritti
  - pubblico


-   enum :status, { draft: 0, published: 1, archived: 2 }
    
- a senso tenere video e note come contenuto? per gestirli meglio? e mettere has_one?
  
- rails g Content user:references list_item:references note_api_url video_provider video_id video_url


- Program


-  inserire ruolo (in realtà c'è già il ruolo nell'item forse si possono aggiungere le certificazioni? e i permessi?)
  - il ruolo viene assegnato come certificazione, dopo aver eseguito la formazione, o avere i requisiti.
    - admin dell'item/progetto
    - tutor
    - insegnanti_interni 
    - proprietari_centri_location
    - professionisti_esterni_adezione_come_referral_o_partecipanti
    - segnalatori 


- dopo l'assegnazione del ruolo gli insegnanti possono creare un program? 
- permessi per ruolo come farli? 
- chi è stato certificato e ha il ruolo di insegnante può attivare il programma di cui è insegnante hai suoi allievi.
-  un utente ha un suo program in base al ruolo e vede i role_cycle che gli sono stati attivati dall'insegnante del progetto 
- un insegnante 
  - può far accedere al pezzo che può insegnare 
  - inserire nuovi utenti 
  - Creare il programma del ciclo che ha il permesso di attivare come insegnante.
- I clienti che attiva l'insegnante, vedranno il ruolo utente e avranno il program step da completare tipo puzzle.... 


- infine pensiamo agli eventi template
  - Tempo (quando, quanto dura)
  - Luogo (dove)
  - Ticket_necessari insegnante 10_clienti
  - Ticket Partecipanti (con diversi ruoli)
  - assegnati - Ciclo Posizione in un albero (parte di un programma/progetto)
  - Eventi padri e figli
  - Prenotazione



- Diario della salute e altro 
- alle matrici che non ci stanno e perciò le matrici come tag che associano x e y
- 



