-- SCD type 2 sur l'emprunteur (méthode du prof, comme snap_customer).
-- À chaque « dbt snapshot », dbt compare les colonnes de check_cols avec la dernière version :
-- si une valeur a changé, l'ancienne ligne est fermée (dbt_valid_to rempli) et une nouvelle ligne est ajoutée.
{% snapshot snap_emprunteur %}
    {{
        config(
            target_schema='silver',
            unique_key='id_emprunteur',
            strategy='check',
            check_cols=['lb_civilite_emprunteur', 'lb_nom_emprunteur', 'lb_prenom_emprunteur', 'dt_naissance_emprunteur',
                        'lb_email_emprunteur', 'cd_postal_emprunteur', 'cd_type_emprunteur', 'cd_statut_emprunteur']
        )
    }}

select
    id_emprunteur,
    lb_civilite_emprunteur,
    lb_nom_emprunteur,
    lb_prenom_emprunteur,
    dt_naissance_emprunteur,
    lb_email_emprunteur,
    cd_postal_emprunteur,
    cd_type_emprunteur,
    cd_statut_emprunteur
from {{ ref('stg_emprunteur') }}

{% endsnapshot %}
