
import os
import sys
import math
import io
import struct
from pathlib import Path
import wave
import numpy as np
import base64
from PIL import Image
from PIL import ExifTags
import cv2
import requests
from flask import Flask, request, jsonify
from flask_cors import CORS
from pymongo import MongoClient
import pymongo
from openai import OpenAI
import face_recognition
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad, unpad




app = Flask(__name__)
CORS(app)


api_key = "keyhere"
client = OpenAI(api_key=api_key)

headers = {
    "Content-Type": "application/json",
    "Authorization": f"Bearer {api_key}"
}


useridunique = "Flask_Database"

uri = "mongodb+srv://sbudhdev:Black!23=;h@your-sight.zl5ej.mongodb.net/?retryWrites=true&w=majority&appName=Your-Sight"
clienteee = MongoClient(uri, server_api= pymongo.server_api.ServerApi(
 version="1", strict=True, deprecation_errors=True))

database = clienteee["Face_Registry"]
collection = database[useridunique]


#add encryption on the error recordings

# def decrypt_data(encrypted_base64_str, key, iv):
#     encrypted_data = base64.b64decode(encrypted_base64_str)
#     cipher = AES.new(key.encode('utf-8'), AES.MODE_CBC, iv.encode('utf-8'))
#     decrypted_data = cipher.decrypt(encrypted_data)
    
#     # Remove padding
#     padding_len = decrypted_data[-1]
#     decrypted_data = decrypted_data[:-padding_len]

#     return decrypted_data.decode('utf-8')  # returns the original Base64 string (audio/image)


# def encrypt_data(plain_base64_string, key, iv):
#     cipher = AES.new(key, AES.MODE_CBC, iv)
    
#     # Padding to 16 bytes
#     pad = 16 - len(plain_base64_string) % 16
#     padded_data = plain_base64_string + chr(pad) * pad
    
#     encrypted_bytes = cipher.encrypt(padded_data.encode('utf-8'))
#     encrypted_b64 = base64.b64encode(encrypted_bytes).decode('utf-8')
#     return encrypted_b64



def encrypt_data(plain_text, key, iv):
    cipher = AES.new(key, AES.MODE_CBC, iv)
    ct_bytes = cipher.encrypt(pad(plain_text.encode('utf-8'), AES.block_size))
    return base64.b64encode(ct_bytes).decode('utf-8')

def decrypt_data(b64_str, key, iv):
    cipher = AES.new(key, AES.MODE_CBC, iv)
    ct_bytes = base64.b64decode(b64_str)
    pt_padded =cipher.decrypt(ct_bytes)
    pt_bytes   = unpad(pt_padded, AES.block_size)
    return pt_bytes.decode('utf-8')






@app.route("/chat", methods=["POST"])
def chat():
    data = request.json
    prompt = data.get("prompt", "")

    if prompt:
        try:
            payload = {
                "model": "gpt-4",  
                "messages": [
                    {"role": "system", "content": "You are a helpful assistant."},
                    {"role": "user", "content": prompt}
                ]
            }

            
            response = requests.post("https://api.openai.com/v1/chat/completions", headers=headers, json=payload)

            if response.status_code == 200:
                response_json = response.json()
                answer_content = response_json['choices'][0]['message']['content']
                print(answer_content)
                return jsonify({"response": str(answer_content)})
            else:
                print(f"error: {response.status_code}, {response.text}")
                return jsonify({"error": f"OpenAI API error: {response.status_code}, {response.text}"}), response.status_code

        except Exception as e:
            print(f"Error: {e}")  
            return jsonify({"error": str(e)}), 500

    return jsonify({"error": "No prompt provided"}), 400


@app.route("/upload_image", methods=["POST"])
def upload_image():
    try:
        data = request.get_json()  
        image_base64 = data.get("image")

        if image_base64:
  
            # image_bytes = base64.b64decode(image_base64) #THIS LINE MIGHT BE USELESS

           
            # with open("received_image.jpg", "wb") as f:
            #     f.write(image_bytes)
            #     print("worked fam")
            # with open("received_image.jpg", "rb") as image_file:
            #     base64_image =  base64.b64encode(image_file.read()).decode('utf-8')

            base64_image = base64.b64encode(base64.b64decode(image_base64)).decode('utf-8')

            payload = {
                "model": "gpt-4o",
                "messages": [
                {
                    "role": "user",
                    "content": [
                    {
                        "type": "text",
                        "text": "You are a assistant to a blind person. Describe the scene in the image, highlighting and mentioning important details. Be precise and give information that would help a person with visual imparements"
                    },
                    {
                        "type": "image_url",
                        "image_url": {
                        "url": f"data:image/jpeg;base64,{base64_image}"
                        }
                    }
                    ]
                }
                ],
            }

            response = requests.post("https://api.openai.com/v1/chat/completions", headers=headers, json=payload)

            # print(response.json())
            response_json = response.json()

          
            answer_content = response_json['choices'][0]['message']['content']
            print(answer_content)
            returnstring =  str(answer_content)

            return jsonify({"description": str(returnstring)})
        else:
            return jsonify({"error": "No image provided"}), 400

    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    app.run(debug=True)


@app.route('/upload_audio', methods=['POST'])
def upload_audio():
    # data = request.json
    data = request.get_json()
    audio_base64 = data.get("audio")
    

    if not audio_base64:
        print("failed")
        return jsonify({"error": "No audio received"}), 400
    print("success")


    audio_bytes = base64.b64decode(audio_base64)


    with open("received_audio.wav", "wb") as f:
        f.write(audio_bytes)

    return jsonify({"message": "audio received "}), 200


@app.route('/upload_image_audio', methods=['POST'])
def upload_image_audio():
    
    audio_file_path = "/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/received_audio.wav"
    final_file_path = "/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/final_audio.wav"
    data = request.get_json()
    audio_base64_encoded = data.get("audio")
    image_base64_encoded = data.get("image")
    uideee = str(data.get("uid"))



    key = b'32characteraesencryptkey12345678'
    iv = b'16charinitvector'

    
    audio_base64 = decrypt_data(audio_base64_encoded, key, iv)
    image_base64 = decrypt_data(image_base64_encoded, key, iv)

    base64_image = base64.b64encode(base64.b64decode(image_base64)).decode('utf-8')
    audio_bytes = base64.b64decode(audio_base64)


   






    with wave.open(audio_file_path, "wb") as wav_file:
        num_channels = 1        # Mono
        sample_width = 2        # 16-bit
        frame_rate = 44100      # 44.1kHz, a common sample rate
        wav_file.setnchannels(num_channels)
        wav_file.setsampwidth(sample_width)
        wav_file.setframerate(frame_rate)
        wav_file.writeframes(audio_bytes)

    # with open("received_audio.wav", "wb") as f:
    #     f.write(audio_bytes)


    # with open("received_audio.mp3", "wb") as f:
    #     f.write(audio_bytes)

    audio_file = open(audio_file_path, "rb")
    transcription = client.audio.transcriptions.create(
        model="whisper-1", 
        file = audio_file
    )

    print(transcription.text)
    print("THIS IS THE TRANSCRIPTION")
    print("THIS IS THE TRANSCRIPTION")
    print("THIS IS THE TRANSCRIPTION")
    print("THIS IS THE TRANSCRIPTION")
    print("THIS IS THE TRANSCRIPTION")
    print("THIS IS THE TRANSCRIPTION")
    transcription = str(transcription.text)
    final_transcription = transcription + ". Remember, This is a blind person you are helping."


    try:

        if image_base64 and audio_base64: #newtinghere

            payload = {
                "model": "gpt-4o",
                "messages": [
                {
                    "role": "user",
                    "content": [
                    {
                        "type": "text",
                        "text": "You are a assistant for a blind person. Fulfil the task they require, making sure you give extra details a blind person would need. The photo given is the blind person's point of view. If they only say the words facial recognition or something close to it, make your return the word: 'face scan'. If they say: 'add new face' then return the word 'adding' and then add a space and then return their name . If they say activate distance scanning, return the word 'distance', but if they say cancel distance scanning, return the word 'cancel', .Their prompt:" + final_transcription
                    },
                    {
                        "type": "image_url",
                        "image_url": {
                        "url": f"data:image/jpeg;base64,{base64_image}"
                        }
                    }
                    ]
                }
                ],
            }

            response = requests.post("https://api.openai.com/v1/chat/completions", headers=headers, json=payload)

            # print(response.json())
            response_json = response.json()

           
            answer_content = response_json['choices'][0]['message']['content']
            print(answer_content)
            returnstring =  str(answer_content)

            array_of_retunr =  returnstring.split(" ")
            if str(array_of_retunr[0]) == "adding":
               print("ADDING FACE RN BRO")
               name = ""
               name = array_of_retunr[1] 
               uideee = str(data.get("uid"))
               collection = database[uideee]
               print(uideee)
               key1 = b'32characteraesencryptkey12345678'
               iv1 = b'16charinitvector'
               name_encrypted = encrypt_data(name, key1, iv1)
               base64_image_encypted = encrypt_data(base64_image, key1, iv1)
               collection.insert_one({"name" : name_encrypted, "Base64" : base64_image_encypted})
               print("poopy")
               return jsonify({
                    "description": encrypt_data("added face", key1, iv1),
                    "audio_base64": encrypt_data("added face", key1, iv1)
                })




            elif returnstring == "face scan":
                image_bytes = base64.b64decode(image_base64) #THIS LINE MIGHT BE USELESS

       
                with open("face_recog.png", "wb") as f:
                    f.write(image_bytes)
                    print("worked fam")
                fr = FaceRecognition(uideee)
                recognized_faces = fr.recognize_from_image("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/face_recog.png")
                print(recognized_faces, "weee")
                print(recognized_faces, "weee")
                print(recognized_faces, "weee")


                speech_file_path = Path(__file__).parent / audio_file_path
                response = client.audio.speech.create(
                    model="tts-1",
                    voice="alloy",
                    input = "The Recognised person is" + recognized_faces
                )

    # response.stream_to_file(speech_file_path)
                response.stream_to_file(final_file_path)
                with open(final_file_path, "rb") as audio_output:
                    final_audio_base64 = base64.b64encode(audio_output.read()).decode('utf-8')


                # for file_name in os.listdir("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces"):
                #     path = os.path.join("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces", file_name)
                #     os.remove(path)
                key1 = b'32characteraesencryptkey12345678'
                iv1 = b'16charinitvector'

                return jsonify({
                    "description": encrypt_data("The Recognised person is" + recognized_faces, key1, iv1),
                    "audio_base64": encrypt_data(final_audio_base64, key1, iv1)
                })
            

            
            elif returnstring == "distance" or returnstring == "Distance.":

                key1 = b'32characteraesencryptkey12345678'
                iv1 = b'16charinitvector'


                encrypted_return_string = encrypt_data("distance", key1, iv1)
                encrypted_return_string1 = encrypt_data("none", key1, iv1)

                return jsonify({
                    "description": encrypted_return_string,
                    "audio_base64": encrypted_return_string1
                })

            elif returnstring == "cancel" or returnstring == "Cancel.":
                key1 = b'32characteraesencryptkey12345678'
                iv1 = b'16charinitvector'


                encrypted_return_string = encrypt_data("cancel", key1, iv1)
                encrypted_return_string1 = encrypt_data("none", key1, iv1)

                return jsonify({
                    "description": encrypted_return_string,
                    "audio_base64": encrypted_return_string1 
                })



                
            
            else:

                speech_file_path = Path(__file__).parent / audio_file_path
                response = client.audio.speech.create(
                    model="tts-1",
                    voice="alloy",
                    input = returnstring
                )

    # response.stream_to_file(speech_file_path)
                response.stream_to_file(final_file_path)
                with open(final_file_path, "rb") as audio_output:
                    final_audio_base64 = base64.b64encode(audio_output.read()).decode('utf-8')


                key1 = b'32characteraesencryptkey12345678'
                iv1 = b'16charinitvector'


                encrypted_return_string = encrypt_data(returnstring, key1, iv1)
                encrypted_audio = encrypt_data(final_audio_base64, key1, iv1)

                return jsonify({
                    "description": encrypted_return_string,
                    "audio_base64": encrypted_audio
                })



            # return jsonify({"description": str(returnstring)})        #TURN THIS INTO RETURNING A AUDIO FILE TO BE PLAYED
        else:
            # return jsonify({"error": "No image/audio provided"}), 400
            with open("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/error-recording.wav", "rb") as audio_output:
                final_audio_base64_error = base64.b64encode(audio_output.read()).decode('utf-8')

            return jsonify({
                "description": encrypt_data("Error : No image/audio", key1, iv1),
                "audio_base64": encrypt_data(final_audio_base64_error, key1, iv1)
            })#newtinghere
            

    except Exception as e:
        with open("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/error-recording2.wav", "rb") as audio_output:
                final_audio_base64_error = base64.b64encode(audio_output.read()).decode('utf-8')

        return jsonify({
            "description": encrypt_data("Error code: No image/audio", key1, iv1),
            "audio_base64": encrypt_data(final_audio_base64_error, key1, iv1)
        })#newtinghere
    #error recording is just saying: no image or audio
    #error recording 2 is saying 

@app.route('/upload_face_scan', methods=['POST']) #unused
def face_scan():
    data = request.get_json()
    facescan = data.get("face_scan")
    if facescan:
            
        image_bytes = base64.b64decode(facescan) #THIS LINE MIGHT BE USELESS

      
        with open("face_recog.png", "wb") as f:
            f.write(image_bytes)
            print("worked fam")
        fr = FaceRecognition()
        recognized_faces = fr.recognize_from_image("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/face_recog.png")
        print("Recognized faces:", recognized_faces)
        
@app.route('/device_id', methods=['POST'])
def mongo_cluster():
    try:
        data = request.get_json()
        uid = data.get("device_id")
        global useridunique
        useridunique = uid
        collection = database[useridunique]
        # if a collection doesnt exist
        collection_list = database.list_collection_names()
        if useridunique in collection_list:
            print("alr there")
            pass
        else:
            print("ooo a new one")
            database.create_collection(useridunique)
    except:
        print("Ignore this bruv, it worked. The UID was: " + uid )


    




    
























# def confidence(face_distance):
#     face_distance = min(1.0, max(0.0, face_distance))
#     range_val = (1.0 - 0.6)
#     linear_val = (1.0 - face_distance) / range_val * 2.0

#     if face_distance > 0.6:
#         return str(round(linear_val * 100, 2)) + "%"
#     else:
#         value = (linear_val + ((1.0 - linear_val) * math.pow((linear_val - 0.5) * 2, 0.2))) * 100
#         return str(round(value, 2)) + "%"

class FaceRecognition:
    def __init__(self, uidde):
        self.face_location = []
        self.face_encoding = []
        self.face_names = []
        self.known_face_encodings = []
        self.known_face_names = []
        self.collectioninfo = database[uidde]
        self.encode_faces()
        # self.value = 0
        
    
    def encode_faces(self):
        collect = self.collectioninfo
        cursor = collect.find({})
        data_list = []
        for document in cursor:
            print("boom one doc")
            base64_value_encoded = document.get("Base64", None) 
            name_value_encoded = document.get("name", None)
            
            key = b'32characteraesencryptkey12345678'
            iv = b'16charinitvector'

            base64_value = decrypt_data(base64_value_encoded, key, iv)
            name_value = decrypt_data(name_value_encoded, key, iv)

            if base64_value is not None and name_value is not None:  
                data_list.append({"name": name_value, "Base64": base64_value})

        print(len(data_list))
        for document in data_list:
            name = document.get("name")  
            base64_string = document.get("Base64")
            if name and base64_string:
                try:
           
                    # image_data = base64.b64decode(base64_string)
                    # file_path = "/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces/"+ name + ".png"
                    # with open(file_path, "wb") as image_file:
                    #     image_file.write(image_data)
                    # print(f"Saved {file_path}")



                    try:
                        image_data = base64.b64decode(base64_string)




                        # image = Image.open(io.BytesIO(image_data))
                        # image = image.convert("RGB")  
                        image = Image.open(io.BytesIO(image_data))
                        try:
                            for orientation in ExifTags.TAGS.keys():
                                if ExifTags.TAGS[orientation] == 'Orientation':
                                    break
                            exif = image._getexif()
                            if exif is not None:
                                orientation_value = exif.get(orientation, None)
                                if orientation_value == 3:
                                    image = image.rotate(180, expand=True)
                                elif orientation_value == 6:
                                    image = image.rotate(270, expand=True)
                                elif orientation_value == 8:
                                    image = image.rotate(90, expand=True)
                        except Exception as e:
                            print(f"EXIF rotation failed: {e}")
                        image = image.convert("RGB")





                        file_path = f"/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces/{name}.jpg"
                        image.save(file_path, format="JPEG", quality=95)
                        print(f"Saved fixed image: {file_path}")

                        try:
                            with Image.open(file_path) as img:
                                img.verify()
                                print(f" Image '{file_path}' is valid.")
                        except Exception as e:
                                print(f" Image '{file_path}' is corrupted: {e}")
                    except Exception as e:
                        print(f"Error decoding/saving image for {name}: {e}")





                except Exception as e:
                    print(f"Error saving {name}: {e}")



            


        for image in os.listdir('/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces'): #these 2 need to be turned into functions that connect to mongo to get known face names
            print("testing 1 boom boom")
            face_image = face_recognition.load_image_file(f'/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/known_faces/{image}')
            face_locations = face_recognition.face_locations(face_image, number_of_times_to_upsample=2)
            print(f"Detected face locations: {face_locations}") 
            face_encodings = face_recognition.face_encodings(face_image, face_locations, num_jitters=10)#if needed, dont give face_locations
            print(f"Checking image: {image}")
            print(f"Face encodings output: {face_encodings}")
            print("testing 1.5 boom boom")
            if face_encodings:  
                print("Face encodings were found")
                face_encoding = face_encodings[0]
                self.known_face_encodings.append(face_encoding)
                self.known_face_names.append(os.path.splitext(image)[0])  
        print("Encoded faces:", self.known_face_names)

    def recognize_from_image(self, image_path):
        
        # image = face_recognition.load_image_file(image_path)
        # small_image = cv2.resize(image, (0, 0), fx=0.5, fy=0.5)
        # rgb_small_image = np.ascontiguousarray(small_image[:, :, ::-1])

       
        # self.face_location = face_recognition.face_locations(rgb_small_image)
        # self.face_encoding = face_recognition.face_encodings(rgb_small_image, self.face_location)

        
        # self.face_names = []

        # for face_encoding in self.face_encoding:
        #     matches = face_recognition.compare_faces(self.known_face_encodings, face_encoding)
        #     name = 'unknown'
        #     confidence1 = 'unknown'

        #     face_distance = face_recognition.face_distance(self.known_face_encodings, face_encoding)
        #     try:
        #         best_match = np.argmin(face_distance)
        #         if matches[best_match]:
        #             name = self.known_face_names[best_match]
        #             confidence1 = confidence(face_distance[best_match])
        #             self.face_names.append(f'{name} ({confidence1})')
        #     except Exception as e:
        #         print("No match found:", e)

       
        # return self.face_names








        # image = face_recognition.load_image_file(image_path)
        # image = cv2.imread(image_path)
        # print("Point 1 check") 
        # small_frame = cv2.resize(image, (0, 0), fx=0.7, fy=0.7)
        # rgb_small_frame = np.ascontiguousarray(small_frame[:, :, ::-1])


        # self.face_location = face_recognition.face_locations(rgb_small_frame)
        
        # self.face_encoding = face_recognition.face_encodings(rgb_small_frame, self.face_location,num_jitters=10)#CHANGE IS HEREEEEEEINNIT TING

        # print("Point 2 check")
        # self.face_names = []
        # for face_encoding in self.face_encoding:
        #     print("Point 2.5 check")
        #     matches = face_recognition.compare_faces(self.known_face_encodings, face_encoding, tolerance=0.75)
        #     name = 'unknown'
    

        #     print("Point 3 check")
        #     face_distance = face_recognition.face_distance(self.known_face_encodings, face_encoding)
        #     print("Matches:", matches)

        #     try:
        #         best_match = np.argmin(face_distance)
        #         print("Point 3.5 check")
        #         if matches[best_match]:
        #             name = self.known_face_names[best_match]
        #             # confidence1 = confidence(face_distance[best_match])
        #             print("Point 4 check")
        #             return name
        #     except:
        #         print("No faces")
                        
        # return "i dunno"
        image = cv2.imread(image_path)
        small_frame = cv2.resize(image, (0, 0), fx=1, fy=1)
        rgb_small_frame = np.ascontiguousarray(small_frame[:, :, ::-1])

       
        face_locations = face_recognition.face_locations(rgb_small_frame, number_of_times_to_upsample=2)
        face_encodings = face_recognition.face_encodings(
            rgb_small_frame,
            face_locations,
            num_jitters=10
        )

       
        if not face_encodings:
            return "no_face_detected"

       
        best_match_name = "unknown"
        best_match_distance = float("inf")

       
        for enc in face_encodings:
            
            distances = face_recognition.face_distance(self.known_face_encodings, enc)
            if len(distances) == 0:
                continue

            idx = np.argmin(distances)
            dist = distances[idx]

           
            if dist < best_match_distance:
                best_match_distance = dist
                
                if dist <= 0.6:
                    best_match_name = self.known_face_names[idx]
                else:
                    best_match_name = "unknown"

      
        return best_match_name


# if __name__ == "__main__":
#     fr = FaceRecognition()
#     recognized_faces = fr.recognize_from_image("/Users/shanaybudhdev/VSC/blindness/flutter_app/flask_RESTAPI/face_recog.jpg")
#     print("Recognized faces:", recognized_faces)

             










# from flask import Flask, request, jsonify
# import base64

# app = Flask(__name__)

# @app.route("/upload_image", methods=["POST"])
# def upload_image():
#     try:
#         data = request.get_json()  # Ensure you're receiving JSON
#         image_base64 = data.get("image")

#         if image_base64:
#             # Decode the image
#             image_bytes = base64.b64decode(image_base64)

#             # Optionally, save the image to verify it's being decoded properly
#             with open("received_image2.jpg", "wb") as f:
#                 f.write(image_bytes)
#                 print("worked fam")

#             # Return success response (you can customize this)

#             return jsonify({"message": "Image successfully uploaded"})
#         else:
#             return jsonify({"error": "No image provided"}), 400

#     except Exception as e:
#         return jsonify({"error": str(e)}), 500

# if __name__ == "__main__":
#     app.run(debug=True)






