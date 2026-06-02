from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime

default_args = {
    "owner": "data-engineering",
    "start_date": datetime(2024, 1, 1),
    "retries": 1
}

with DAG(
    dag_id="ticketmaster_dbt_pipeline",
    default_args=default_args,
    schedule_interval="@daily",
    catchup=False
) as dag:

    run_hub = BashOperator(
        task_id="run_hub",
        bash_command="export PATH=$PATH:/home/airflow/.local/bin && cd /opt/airflow/dbt && dbt run --select hub_event"
    )

    run_sat = BashOperator(
        task_id="run_sat",
        bash_command="export PATH=$PATH:/home/airflow/.local/bin && cd /opt/airflow/dbt && dbt run --select sat_event_details"
    )

    run_marts = BashOperator(
        task_id="run_marts",
        bash_command="export PATH=$PATH:/home/airflow/.local/bin && cd /opt/airflow/dbt && dbt run --select dim_events fact_events"
    )

    run_tests = BashOperator(
        task_id="run_tests",
        bash_command="export PATH=$PATH:/home/airflow/.local/bin && cd /opt/airflow/dbt && dbt test"
    )

    run_hub >> run_sat >> run_marts >> run_tests
