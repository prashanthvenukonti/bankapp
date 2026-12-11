pipeline {
    agent any
    tools {
        maven 'maven'
        jdk 'jdk21'
    }

    stages {
        stage ('CheckOut from Git') {
            steps {
                git branch: 'main', url:'https://github.com/prashanthvenukonti/bankapp.git'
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
