FROM ros:jazzy-ros-base

# 1. Install System Dependencies
# net-tools and iputils-ping are for debugging network issues
RUN apt-get update && apt-get install -y \
    python3-pip \
    ros-jazzy-cv-bridge \
    ros-jazzy-sensor-msgs-py \
    ros-jazzy-rqt-image-view \ 
    ros-jazzy-rqt-graph \
    ros-jazzy-rviz2 \
    ros-jazzy-rviz-common \
    ros-jazzy-rviz-default-plugins \
    net-tools \
    gosu \
    iputils-ping \
    x11-apps \
    && rm -rf /var/lib/apt/lists/*

# 2. Install Python Dependencies for DICOM
RUN pip install pydicom pynetdicom "numpy<2" opencv-python-headless gdcm pylibjpeg pyjpegls scipy --break-system-packages

# 3. Create user matching host UID/GID
ARG USER_ID=1000
ARG GROUP_ID=1000
RUN groupadd --gid ${GROUP_ID} -o appuser && \
    useradd --uid ${USER_ID} --gid ${GROUP_ID} -m -s /bin/bash -o appuser && \
    mkdir -p /ros2_ws && chown -R appuser:appuser /ros2_ws

# 4. Setup Workspace
WORKDIR /ros2_ws

RUN echo "source /opt/ros/jazzy/setup.bash" >> ~/.bashrc
