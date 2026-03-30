ZIP_NAME = Eclipse-Shader-TFC-v1.7.zip

.PHONY: zip clean

zip:
	cd . && zip -r $(ZIP_NAME) . \
		-x ".git/*" \
		-x "Eclipse-Shader-Unstable/*" \
		-x "*.zip" \
		-x "*.DS_Store" \
		-x "__MACOSX/*" \
		-x "Makefile" \
		-x "PLAN.md" \
		-x "photo_*" \
		-x "crop_*"

clean:
	rm -f $(ZIP_NAME)
