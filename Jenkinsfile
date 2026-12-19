pipeline {
    agent any

    parameters {
        booleanParam(name: 'DESTROY', defaultValue: false, description: 'Destroy DEV infrastructure after approval')
    }

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        TF_IN_AUTOMATION = 'true'
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }

        stage('Format and validate') {
            steps {
                dir('envs/dev') {
                    sh 'terraform fmt -check -recursive'
                    sh 'terraform init -input=false -backend=false'
                    withCredentials([string(credentialsId: 'blogflow-db-password', variable: 'TF_VAR_database_password')]) {
                        sh 'terraform validate'
                    }
                }
            }
        }

        stage('Initialize remote backend') {
            steps {
                dir('envs/dev') {
                    sh 'terraform init -input=false -reconfigure'
                }
            }
        }

        stage('Plan') {
            steps {
                dir('envs/dev') {
                    withCredentials([string(credentialsId: 'blogflow-db-password', variable: 'TF_VAR_database_password')]) {
                        sh 'terraform plan -var-file=dev.tfvars -out=tfplan'
                    }
                    archiveArtifacts artifacts: 'tfplan', fingerprint: true
                }
            }
        }

        stage('Approval') {
            when { expression { !params.DESTROY } }
            steps {
                input message: 'Apply the DEV Terraform plan?', ok: 'Apply'
            }
        }

        stage('Apply') {
            when { expression { !params.DESTROY } }
            steps {
                dir('envs/dev') {
                    sh 'terraform apply -input=false tfplan'
                    sh 'terraform output -json > terraform-outputs.json'
                    archiveArtifacts artifacts: 'terraform-outputs.json', fingerprint: true
                }
            }
        }

        stage('Destroy approval') {
            when { expression { params.DESTROY } }
            steps {
                input message: 'Destroy DEV infrastructure?', ok: 'Destroy'
            }
        }

        stage('Destroy') {
            when { expression { params.DESTROY } }
            steps {
                dir('envs/dev') {
                    withCredentials([string(credentialsId: 'blogflow-db-password', variable: 'TF_VAR_database_password')]) {
                        sh 'terraform destroy -var-file=dev.tfvars -auto-approve'
                    }
                }
            }
        }
    }

    post {
        success { echo 'Infrastructure pipeline succeeded' }
        failure { echo 'Infrastructure pipeline failed' }
        always { cleanWs() }
    }
}
