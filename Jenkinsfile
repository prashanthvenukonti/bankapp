pipeline {
    agent any
    tools {
        maven 'maven'
        jdk 'jdk21'
    }

    stages {
        stage ('CheckOut from Git') {
            steps {
                git branch: 'prod', url:'https://github.com/bkrrajmali/bankapp.git'
            }
        }

        stage ('Maven Compile') {
            steps {
                echo "This is Maven Compile Stage"
                dir('backend') {
                    sh 'mvn -B compile'
                }
            }
        }
    }
}
