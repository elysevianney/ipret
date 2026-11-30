-- Étape 1 : nettoyer le texte. '', '-', 'N/A' et 'NULL' écrits dans le fichier deviennent un vrai NULL (règle R3)
with source_pret as
(
select
    case when upper(trim(id_pret))                      in ('', '-', 'N/A', 'NULL') then null else trim(id_pret)                      end as id_pret,
    case when upper(trim(dt_pret))                      in ('', '-', 'N/A', 'NULL') then null else trim(dt_pret)                      end as dt_pret_raw,
    case when upper(trim(mt_pret))                      in ('', '-', 'N/A', 'NULL') then null else trim(mt_pret)                      end as mt_pret_raw,
    case when upper(trim(nb_duree_remboursement))       in ('', '-', 'N/A', 'NULL') then null else trim(nb_duree_remboursement)       end as nb_duree_remboursement_raw,
    case when upper(trim(tx_interet_pret))              in ('', '-', 'N/A', 'NULL') then null else trim(tx_interet_pret)              end as tx_interet_pret_raw,
    case when upper(trim(cd_type_pret))                 in ('', '-', 'N/A', 'NULL') then null else trim(cd_type_pret)                 end as cd_type_pret,
    case when upper(trim(id_emprunteur))                in ('', '-', 'N/A', 'NULL') then null else trim(id_emprunteur)                end as id_emprunteur,
    case when upper(trim(cd_statut_pret))               in ('', '-', 'N/A', 'NULL') then null else trim(cd_statut_pret)               end as cd_statut_pret,
    case when upper(trim(cd_periodicite_remboursement)) in ('', '-', 'N/A', 'NULL') then null else trim(cd_periodicite_remboursement) end as cd_periodicite_remboursement
from {{ source('bronze', 'tb_pret') }}
),

-- Étape 2 : typer les dates, montants, durées et taux
cleaned_pret as
(
select
    id_pret,
    dt_pret_raw,
    -- Règle R5 : on reconnaît le format à la forme de la date, puis on convertit.
    -- Pas de simple coalesce de try_to_date : Snowflake lit '17/04/16' en 'DD/MM/YYYY' comme l'an 16.
    case
        when regexp_like(dt_pret_raw, '[0-9]{2}/[0-9]{2}/[0-9]{4}')     then try_to_date(dt_pret_raw, 'DD/MM/YYYY')
        when regexp_like(dt_pret_raw, '[0-9]{4}-[0-9]{2}-[0-9]{2}')     then try_to_date(dt_pret_raw, 'YYYY-MM-DD')
        when regexp_like(dt_pret_raw, '[0-9]{2}-[0-9]{2}-[0-9]{4}')     then try_to_date(dt_pret_raw, 'DD-MM-YYYY')
        when regexp_like(dt_pret_raw, '[0-9]{2}[.][0-9]{2}[.][0-9]{4}') then try_to_date(dt_pret_raw, 'DD.MM.YYYY')
        when regexp_like(dt_pret_raw, '[0-9]{2}/[0-9]{2}/[0-9]{2}')     then try_to_date(left(dt_pret_raw, 6) || '20' || right(dt_pret_raw, 2), 'DD/MM/YYYY')
    end as dt_pret,
    mt_pret_raw,
    -- Règle R6 : on garde les chiffres, la virgule, le point et le signe moins,
    -- la virgule devient un point, puis on convertit. '444 000,00 €' donne 444000.00
    try_to_decimal(replace(regexp_replace(mt_pret_raw, '[^0-9,.-]', ''), ',', '.'), 12, 2) as mt_pret,
    nb_duree_remboursement_raw,
    try_to_number(nb_duree_remboursement_raw) as nb_duree_remboursement,     -- en mois
    tx_interet_pret_raw,
    -- Taux gardé en pourcentage : 3,68 % donne 3.68 (et non 0.0368)
    try_to_decimal(replace(regexp_replace(tx_interet_pret_raw, '[^0-9,.-]', ''), ',', '.'), 5, 2) as tx_interet_pret,
    cd_type_pret,
    id_emprunteur,
    cd_statut_pret,
    cd_periodicite_remboursement
from source_pret
)

-- Règle R4 : 2 000 lignes de TB_PRET sont des copies exactes. On garde une ligne par id_pret.
select
    *,
    row_number() over (
        partition by id_pret
        order by dt_pret, mt_pret
    ) as rn
from cleaned_pret
