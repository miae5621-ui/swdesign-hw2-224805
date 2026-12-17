# 공통 설정. 학번 저장소 이름에 맞게 IMAGE 를 바꾸거나 환경 변수로 넘긴다.
IMAGE="${IMAGE:-ghcr.io/miae5621-ui/swdesign-hw2-224805}"
PROXY_PORT=8080
BLUE_PORT=8081      # v0.1.0
GREEN_PORT=8082     # v0.2.0
DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
