# InnoTech X-ray service: /predict with Grad-CAM (Lambda container image)
FROM public.ecr.aws/lambda/python:3.12

ENV TF_CPP_MIN_LOG_LEVEL=2 \
    MODEL_PATH=/var/task/ResNet50_merged_fixed.keras \
    GRADCAM_TARGET_LAYER=conv4_block6_out

COPY xray/requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# Model (92 MB) comes from the team Drive folder at build time, so the repo stays small.
ARG MODEL_DRIVE_ID=1dShO6i6sJ3rA-f8UcqB13zyI09Fp9bmp
RUN python -c "import urllib.request; \
    urllib.request.urlretrieve('https://drive.usercontent.google.com/download?id=${MODEL_DRIVE_ID}&export=download&confirm=t', '/var/task/ResNet50_merged_fixed.keras')"

COPY xray/app.py xray/lambda_handler.py ${LAMBDA_TASK_ROOT}/

# Fail the build (not the cold start) if TensorFlow/Keras cannot load the model or find the Grad-CAM layer.
RUN python -c "import os, keras; m = keras.models.load_model(os.environ['MODEL_PATH'], compile=False); print('layers', len(m.layers)); print('model loads OK')"

CMD ["lambda_handler.handler"]
