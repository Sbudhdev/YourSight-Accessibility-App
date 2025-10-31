import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'dart:io';
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:typed_data';  
import 'package:just_audio/just_audio.dart' as justaudioplayers;
import 'package:flutter_udid/flutter_udid.dart';
import 'package:audioplayers/audioplayers.dart' as audioplayers;
import 'package:flutter/services.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math' as math;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  

  final cameras = await availableCameras();
  final firstCamera = cameras.first;
  

  runApp(ChatGPTApp(camera: firstCamera));
}

class ChatGPTApp extends StatelessWidget {
  final CameraDescription camera;

  const ChatGPTApp({Key? key, required this.camera}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ChatScreen(camera: camera),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final CameraDescription camera;
  const ChatScreen({super.key, required this.camera});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late CameraController _cameraController;
  final record = AudioRecorder();
  bool _isRecording = false;
  File? _imageFile;
  String? _audioFilePath;
  String? recordingPath;
  final player = justaudioplayers.AudioPlayer();
  String? deviceId;
  final audioplayer = audioplayers.AudioPlayer();
  bool lidarActive = false;
  Timer? _lidarTimer;
  
  
  

  @override
  void initState() {
    super.initState();
    print("the innit stuff is launched");
    WidgetsBinding.instance.addPostFrameCallback((_) => checkTermsAcceptance(context));
    WidgetsBinding.instance.addPostFrameCallback((_) => Intro(context));
    _initializeCamera();
    _sendDeviceIdToBackend();
    _startLiDARLoop();
  }


  void checkTermsAcceptance(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool('accepted_terms') ?? false;

    if (!accepted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Terms & Privacy Policy'),
          content: const Text(
            'By using this app, you agree to the Terms and Conditions and Privacy Policy.',
          ),
          actions: [
            TextButton(
              child: const Text('View Terms'),
              onPressed: () {
                launchUrl(Uri.parse('https://shanayb.github.io/'));
              },
            ),
            TextButton(
              child: const Text('View Privacy Policy'),
              onPressed: () {
                launchUrl(Uri.parse('https://shanayb.github.io/'));
              },
            ),
            ElevatedButton(
              child: const Text('Accept'),
              onPressed: () {
                prefs.setBool('accepted_terms', true);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
    }
  }

//   void Intro(BuildContext context) async {
//   final prefs = await SharedPreferences.getInstance();
//   final accepted = prefs.getBool('accepted_terms') ?? false;

//   if (!accepted) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => AlertDialog(
//         title: const Text('Terms & Privacy Policy'),
//         content: const Text(
//           'Welcome to YourSight, made by Shanay Budhdev! This app was built to be your AI powered assistive tool, aimed at helping out with sight based tasks. For most tasks, just point your camera at the target object or scene and hit start recording. The App will take a photo and you ca say your command and hit stop recording. If you want to add a face to your facial recognition list, say "adding face" and then state the name. If you want to run facial recognition, say "Face scan". To start distance scanning with auditory cues, say "Activate distance scanning" and to stop it, hit the record button. Thank you and enjoy!',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () async {
//               await prefs.setBool('accepted_terms', true);
//               Navigator.of(context).pop();
//             },
//             child: const Text('OK!'),
//           ),
//         ],
//       ),
//     );
//   }
// }

void Intro(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final accepted = prefs.getBool('accepted_terms') ?? false;

  if (!accepted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {

        audioplayer.play(audioplayers.AssetSource('introduction.wav'));

        return AlertDialog(
          title: const Text('Terms & Privacy Policy'),
          content: const Text(
            'Welcome to YourSight, made by Shanay Budhdev! This app was built to be your AI powered assistive tool, aimed at helping out with sight based tasks. For most tasks, just point your camera at the target object or scene and hit start recording. The App will take a photo and you can say your command and hit stop recording. If you want to add a face to your facial recognition list, say "adding face" and then state the name. If you want to run facial recognition, say "Face scan". To start distance scanning with auditory cues, say "Activate distance scanning" and to stop it, hit the record button. Thank you and enjoy!',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await audioplayer.stop();

                await prefs.setBool('accepted_terms', true);
                Navigator.of(context).pop();
              },
              child: const Text('OK!'),
            ),
          ],
        );
      },
    );
  }
}
















  void _initializeCamera() {
    print("debug ting");
    _cameraController = CameraController(widget.camera, ResolutionPreset.medium);
    _cameraController.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
    });
  }
  Future<void> _sendDeviceIdToBackend() async {
  // void _sendDeviceIdToBackend() async {
    print("uid");
    try {
      // deviceId = await FlutterUdid.udid;
      String deviceId = await FlutterUdid.udid;
      print("Device ID: $deviceId");

      // final url = Uri.parse('https://shanaybudhdev.pythonanywhere.com/device_id'); 
      // final response = await http.post(
      //   url,
      //   headers: {"Content-Type": "application/json"},
      //   body: jsonEncode({"device_id": deviceId}),
      // );

      // if (response.statusCode == 200) {
      //   print(" ID sent : ${response.body}");
      // } else {
      //   print("failed to send  ID: ${response.statusCode}, ${response.body}");
      // }
    } catch (e) {
      print("error  sending device id: $e");
    }
  }
  

  // Future<void> _checkLiDARDistance() async {
  //   if (!lidarActive) {
  //     print("LiDAR is not active");
  //     return;
  //   }

  //   try {
  //     // final double distance = await platform.invokeMethod('getLiDARDistance');
  //     final double distance = await platform.invokeMethod('getDistance');
  //     print("LiDAR distance $distance meters");
     
  //     await _playToneBasedOnDistance(distance);
  //   } on PlatformException catch (e) {
  //     print("failed to get distance: ${e.message}");
  //   }
  // }
  static const platform = MethodChannel('com.yourdomain.lidar/distance');
  Future<void> _checkLiDARDistance() async {
  if (!lidarActive) {
    print("LiDAR  not active");
    return;
  }

  try {
    final double distance = await platform.invokeMethod('getDistance');
    print("LiDAR distance $distance meters");
    await _playToneBasedOnDistance(distance);
  } on PlatformException catch (e) {
    print("failed to get distance: ${e.message}");
    //lidar not avaliable, ERR MSG
    await audioplayer.play(audioplayers.AssetSource('LIDAR.wav'));
  }
}
  static const _stream = EventChannel('com.yourdomain.lidar/stream');
  StreamSubscription? _sub;

  void _startListeningStream() {
    _sub = _stream.receiveBroadcastStream().listen((_) {});
  }
  void _stopListeningStream() {
    _sub?.cancel();
  }


  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
  _stopLiDARLoop;
  if (_isRecording) {
    print("stopping recorder");
    String? filePath = await record.stop();
    print("recorder stopped.");

    if (filePath != null && await File(filePath).exists()) {
      setState(() {
        _isRecording = false;
        _audioFilePath = filePath;
      });
      print("recording saved: $filePath");
      await _sendDataToBackend();
    } else {
      print("error saving audio");
    }
  } else {
    await platform.invokeMethod('stopLiDAR');
    _stopLiDARLoop();
   
    final image = await _cameraController.takePicture();
    setState(() {
      _imageFile = File(image.path);
    });
    print("Photo taken at ${_imageFile?.path}");
    await _checkLiDARDistance();     //     HERE THE FUNCTION IS BEING CALLED


   
    if (await record.hasPermission()) {
      final directory = await getApplicationDocumentsDirectory();
      String _audioFilePath = path.join(directory.path, 'recording.aac');
      print("starting recorder at $_audioFilePath...");

      try {
        await record.start(const RecordConfig(), path: _audioFilePath);
        setState(() => _isRecording = true);
        print("recorder started: $_audioFilePath");
      } catch (e) {
        print("error starting : $e");
        await audioplayer.play(audioplayers.AssetSource('MIC_ERR.wav'));
        //ERR MSG
      }
    } else {
      print("No permission for recorder");
      await audioplayer.play(audioplayers.AssetSource('PERMISSIONS.wav'));

      //please allow mic and camera permissions in settings ERR MSG

    }
  }
}

void _startLiDARLoop() {
  _lidarTimer?.cancel(); 
  
  _lidarTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
    if (lidarActive) {
      _checkLiDARDistance();
    } else {
      print("LiDAR loop paused (lidarActive = false)");
    }
  });
}

void _stopLiDARLoop() {
  _lidarTimer?.cancel();
  _lidarTimer = null;
  print("LiDAR loop stopped");
}





String normalizeBase64(String b64) {
  final len = b64.length;
  final pad = len % 4;
  if (pad > 0) {
    b64 += '=' * (4 - pad);
  }
  return b64;
}

String encryptData(String base64Data, String keyStr, String ivStr) {
  final key = encrypt.Key.fromUtf8(keyStr); // 16/24/32 chars
  final iv = encrypt.IV.fromUtf8(ivStr);    // 16 chars (AES block size)

  final encrypter = encrypt.Encrypter(encrypt.AES(key, mode: encrypt.AESMode.cbc));
  

  final encrypted = encrypter.encrypt(base64Data, iv: iv);
  
  return encrypted.base64;
}

String decryptFromBase64(String encryptedBase64, String keyStr, String ivStr) {
  final key = encrypt.Key.fromUtf8(keyStr); // 16/24/32 chars
  final iv = encrypt.IV.fromUtf8(ivStr); 


  final encrypter = encrypt.Encrypter(encrypt.AES(key, mode: encrypt.AESMode.cbc));
  // final encrypted = encrypt.Encrypted(base64.decode(encryptedBase64));
  final encrypted = encrypt.Encrypted(base64.decode(base64.normalize(encryptedBase64)));

  final decrypted = encrypter.decrypt(encrypted, iv: iv);

  // Remove padding manually if needed (Flask padded with chr(pad) * pad)
  // int pad = decrypted.codeUnitAt(decrypted.length - 1);
  // return decrypted.substring(0, decrypted.length - pad);
  return decrypted;
  // final key = encrypt.Key.fromUtf8(keyStr); // 16/24/32 chars
  // final iv = encrypt.IV.fromUtf8(ivStr); // Initialization vector (16 bytes)

  // final encrypter = encrypt.Encrypter(encrypt.AES(key, mode: encrypt.AESMode.cbc));

  
  // int paddingLength = encryptedBase64.length % 4;
  // if (paddingLength != 0) {
  //   encryptedBase64 = encryptedBase64.padRight(encryptedBase64.length + (4 - paddingLength), '=');
  // }

  
  // final encryptedData = encrypt.Encrypted(base64.decode(encryptedBase64));

  
  // final decrypted = encrypter.decrypt(encryptedData, iv: iv);

  
  // int pad = decrypted.codeUnitAt(decrypted.length - 1);
  // return decrypted.substring(0, decrypted.length - pad); // Removing padding
  // final key = encrypt.Key.fromUtf8(keyStr);   // must be 16/24/32 chars
  // final iv  = encrypt.IV.fromUtf8(ivStr);     // must be 16 chars

  // final encrypter = encrypt.Encrypter(
  //   encrypt.AES(key, mode: encrypt.AESMode.cbc),
  // );


  // final cleanBase64 = _sanitizeBase64(encryptedBase64);
  // final encryptedBytes = base64.decode(cleanBase64);
  // final encrypted = encrypt.Encrypted(encryptedBytes);


  // final decrypted = encrypter.decrypt(encrypted, iv: iv);

  
  // final padLen = decrypted.codeUnitAt(decrypted.length - 1);
  // return decrypted.substring(0, decrypted.length - padLen);

}


// Future<void> _playToneBasedOnDistance(double meters) async {
//   const double maxdistance = 5.0; 
//   double normalized = (1 - (meters / maxdistance)).clamp(0.0, 1.0);

  
//   double pitch = 0.5 + normalized * 1.5; 
//   double volume = 0.2 + normalized * 0.8;

//   try {
//     await audioplayer.setPlaybackRate(pitch);
//     await audioplayer.setVolume(volume);

   
//     // await audioplayer.play(AssetSource('audio/beep.wav')); 
//     await audioplayer.play(audioplayers.AssetSource('beep.wav'));

//   } catch (e) {
//     print("error playing tone: $e");
//   }
// }
Future<void> _playToneBasedOnDistance(double meters) async {
  
  const double maxDistance = 1.5;


  double normalized = (1 - (meters / maxDistance)).clamp(0.0, 1.0);


  double shaped = math.pow(normalized, 4).toDouble();

  const double minPitch = 0.5;
  const double maxPitch = 6.0;
  double pitch = minPitch + (maxPitch - minPitch) * shaped;


  const double minVolume = 0.1;
  const double maxVolume = 1.0;
  double volume = minVolume + (maxVolume - minVolume) * shaped;

  try {
    await audioplayer.setPlaybackRate(pitch);
    await audioplayer.setVolume(volume);
    await audioplayer.play(audioplayers.AssetSource('beep.wav'));
  } catch (e) {
    print("error playing noise: $e");
  }

  print("Dist: ${meters.toStringAsFixed(2)} m  →  pitch: ${pitch.toStringAsFixed(2)}, vol: ${volume.toStringAsFixed(2)}");
}





Future<void> _sendDataToBackend() async {
  if (_imageFile != null && _audioFilePath != null) {
    try {
      final imageBytes = await _imageFile!.readAsBytes();
      String imageBase64 = base64Encode(imageBytes);

      final audioBytes = await File(_audioFilePath!).readAsBytes();
      String audioBase64 = base64Encode(audioBytes);

      String key = '32characteraesencryptkey12345678';
      String iv = '16charinitvector';

      String encryptedAudio = encryptData(audioBase64, key, iv);
      String encryptedimage = encryptData(imageBase64, key, iv);

      // final urlAudio = Uri.parse('https://shanaybudhdev.pythonanywhere.com/upload_audio');
      // final urlImage = Uri.parse('https://shanaybudhdev.pythonanywhere.com/upload_image');
      // try{
      //   final urlImageAudio = Uri.parse('https://ShanayBudhdev.pythonanywhere.com/upload_image_audio');
      // }catch (e) {
      //   print("The error is in the url EEEEEEEEE");
      //   final urlImageAudio = Uri.parse('https://ShanayBudhdev.pythonanywhere.com/upload_image_audio');
      // }
      print("Test 1, does the url work");
      // final urlImageAudio = Uri.parse('http://abc-ACSSandwich.pythonanywhere.com/upload_image_audio');
      final urlImageAudio = Uri.parse('http://ShanayBudhdev.pythonanywhere.com/upload_image_audio');
      print("Test 1,  the url works YAYAYYAY");
      // final responseAudio = await http.post(
      //   urlAudio,
      //   headers: {"Content-Type": "application/json"},
      //   body: jsonEncode({"audio": audioBase64}),
      // );

      // final responseImage = await http.post(
      //   urlImage,
      //   headers: {"Content-Type": "application/json"},
      //   body: jsonEncode({"image": imageBase64}),
      // );
      print("Test 2, does the send work");
      String deviceId = await FlutterUdid.udid;
      final responseImageAudio = await http.post(
        urlImageAudio,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"image": encryptedimage, "audio": encryptedAudio, "uid" : deviceId}),
      );
      print("Test 2, YAYAYY IT WORKS");
      // if (responseAudio.statusCode == 200) {
      //   print("Audio upload successful: ${responseAudio.body}");
      // } else {
      //   print("Audio upload failed with status: ${responseAudio.statusCode}, message: ${responseAudio.body}");
      // }

      // if (responseImage.statusCode == 200) {
      //   print("Image upload successful: ${responseImage.body}");
      // } else {
      //   print("Image upload failed with status: ${responseImage.statusCode}, message: ${responseImage.body}");
      // }

      if (responseImageAudio.statusCode == 200) {
        print("Img and audio uploaded");

        
        final responseData = json.decode(responseImageAudio.body);
        String audioBase64_encoded = responseData['audio_base64'];
        String transcription_encoded = responseData['description'];
        print("We got the encrypted stuff");

        String decryptedAudioBase64 = decryptFromBase64(normalizeBase64(audioBase64_encoded), key, iv);
        String decryptedTranscription = decryptFromBase64(normalizeBase64(transcription_encoded), key, iv);
        print("done decryption");



        print(decryptedTranscription);
        
       
        
        if(decryptedTranscription == "distance"){
          lidarActive = true;
          
          await platform.invokeMethod('startLiDAR');   
          _startListeningStream();  
          _startLiDARLoop();
        }else if(decryptedTranscription == "cancel"){
          lidarActive = false;
          _stopLiDARLoop();
          _stopListeningStream();
          await platform.invokeMethod('stopLiDAR');
        }else if(decryptedTranscription == "added"){
          lidarActive = false;
          _stopLiDARLoop();
          _stopListeningStream();
          await platform.invokeMethod('stopLiDAR');
          audioplayer.play(audioplayers.AssetSource('face.wav'));

        }else{
          Uint8List audioBytes = base64Decode(decryptedAudioBase64);

          Directory tempDir = await getTemporaryDirectory();
          String audioFilePath = '${tempDir.path}/final_audio.wav';

        
          File audioFile = File(audioFilePath);
          await audioFile.writeAsBytes(audioBytes);

          print("Audio file saved at: $audioFilePath");

        
          // final duration = await player.setUrl(audioFilePath);
          await player.setFilePath(audioFilePath);
          await player.play();


        }
        

       
        // Directory tempDir = await getTemporaryDirectory();
        // String audioFilePath = '${tempDir.path}/final_audio.wav';

       
        // File audioFile = File(audioFilePath);
        // await audioFile.writeAsBytes(audioBytes);

        // print("Audio file saved at: $audioFilePath");

       
        // // final duration = await player.setUrl(audioFilePath);
        // await player.setFilePath(audioFilePath);
        // await player.play();
      } else {
        print("Image upload failed with status: ${responseImageAudio.statusCode}, message: ${responseImageAudio.body}");
        await audioplayer.play(audioplayers.AssetSource('SERVER.wav'));


        //ADD IT HEREEEELSKJDFKLSJDLFKJSD, server error, try again later, ERR MSG


      }
    } catch (e) {

      print("Error sending data to backend: $e");
      await audioplayer.play(audioplayers.AssetSource('WIFI.wav'));


      //ADD IT HEREEEEE, network error, check your wifi, ERR MSG




      // // await player.setFilePath(audioplayer.AssetSource('assets/connectionerror.wav'));
      // // AudioSource source = AudioSource.file(File('path/to/file'));
      // // await player.setAudioSource(source);
      // // await audioplayer.play(audioplayers.AssetSource('audio/sound.mp3'));
      // await player.setFilePath(audioplayers.AssetSource('assets/connectionerror.wav').path);//this should play an audio that plays the error recording when it cant connect to the server
      // await player.play();
    }
  } else {
    print("No image or audio to send."); 
  }
}

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Your Sight")),
//       body: Column(
//         children: [
//           if (_cameraController.value.isInitialized)
//             AspectRatio(
//               aspectRatio: _cameraController.value.aspectRatio,
//               child: CameraPreview(_cameraController),
//             ),
//           const SizedBox(height: 20),
//           ElevatedButton(
//             onPressed: _toggleRecording,
//             child: Text(_isRecording ? "Stop Recording" : "Start Recording"),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: _isRecording ? Colors.red : Colors.blue,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Your Sight")),
//       body: Column(
//         children: [
//          
//           Expanded(
//             flex: 3,
//             child: _cameraController.value.isInitialized
//                 ? CameraPreview(_cameraController)
//                 : const Center(child: CircularProgressIndicator()),
//           ),
//      
//           Expanded(
//             flex: 1,
//             child: Container(
//               width: double.infinity,
//               color: Colors.black12,
//               child: Center(
//                 child: ElevatedButton(
//                   onPressed: _toggleRecording, 
//                   child: Text(_isRecording ? "Stop Recording" : "Start Recording"),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: _isRecording ? Colors.red : Colors.blue,
//                     padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
//                     textStyle: const TextStyle(fontSize: 18),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

// }
@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.black, 
    appBar: AppBar(
  backgroundColor: Colors.black,
  automaticallyImplyLeading: false, 
  title: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      GestureDetector(
        onTap: () {
          // Replace with your actual URL or route
          launchUrl(Uri.parse('https://shanayb.github.io/'));
        },
        child: const Text(
          "Privacy Policy",
          style: TextStyle(color: Colors.blue, fontSize: 14, decoration: TextDecoration.underline),
        ),
      ),
      const Text(
        "Your Sight",
        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      GestureDetector(
        onTap: () {
          // Replace with your actual URL or route
          launchUrl(Uri.parse('https://shanayb.github.io/'));
        },
        child: const Text(
          "Terms & Conditions",
          style: TextStyle(color: Colors.blue, fontSize: 14, decoration: TextDecoration.underline),
        ),
      ),
    ],
  ),
),
    body: Column(
      children: [
       
        Expanded(
          flex: 3,
          child: _cameraController.value.isInitialized
              ? CameraPreview(_cameraController)
              : const Center(child: CircularProgressIndicator()),
        ),
    
        Expanded(
          flex: 1,
          child: SizedBox.expand(
            child: ElevatedButton(
              onPressed: _toggleRecording,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isRecording ? Colors.red : Colors.blue,
                padding: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
              child: Text(
                _isRecording ? "Stop Recording" : "Start Recording",
                style: const TextStyle(
                  fontSize: 28,
                  color: Colors.black, 
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

}








// import 'package:flutter/material.dart';
// import 'package:record/record.dart';
// import 'dart:io';
// import 'dart:async';
// import 'package:camera/camera.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:path/path.dart' as path;
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'dart:typed_data';  
// import 'package:just_audio/just_audio.dart' as justaudioplayers;
// import 'package:flutter_udid/flutter_udid.dart';
// import 'package:audioplayers/audioplayers.dart' as audioplayers;
// import 'package:flutter/services.dart';

// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   final cameras = await availableCameras();
//   final firstCamera = cameras.first;
//   runApp(ChatGPTApp(camera: firstCamera));
// }

// class ChatGPTApp extends StatelessWidget {
//   final CameraDescription camera;
//   const ChatGPTApp({Key? key, required this.camera}) : super(key: key);

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: ChatScreen(camera: camera),
//     );
//   }
// }

// class ChatScreen extends StatefulWidget {
//   final CameraDescription camera;
//   const ChatScreen({super.key, required this.camera});

//   @override
//   _ChatScreenState createState() => _ChatScreenState();
// }

// class _ChatScreenState extends State<ChatScreen> {
//   late CameraController _cameraController;
//   final record = AudioRecorder();
//   bool _isRecording = false;
//   File? _imageFile;
//   String? _audioFilePath;
//   final player = justaudioplayers.AudioPlayer();
//   final audioplayer = audioplayers.AudioPlayer();
//   bool lidarActive = true; // Control variable
//   Timer? _lidarTimer;
//   static const platform = MethodChannel('com.shanay.lidar/distance');

//   @override
//   void initState() {
//     super.initState();
//     _initializeCamera();
//     _startLidarMonitoring();
//   }

//   @override
//   void dispose() {
//     _cameraController.dispose();
//     _lidarTimer?.cancel();
//     super.dispose();
//   }

//   void _initializeCamera() {
//     _cameraController = CameraController(widget.camera, ResolutionPreset.medium);
//     _cameraController.initialize().then((_) {
//       if (!mounted) return;
//       setState(() {});
//     });
//   }

//   void _startLidarMonitoring() {
//     _lidarTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
//       if (!lidarActive) return;
//       try {
//         final distance = await platform.invokeMethod('getDistance');
//         if (distance is double || distance is int) {
//           _handleLidarDistance(distance.toDouble());
//         }
//       } catch (e) {
//         print("Error getting distance: $e");
//       }
//     });
//   }

//   void _handleLidarDistance(double distance) async {
//     double normalized = (1.0 - (distance.clamp(0.0, 2.0) / 2.0));
//     final volume = normalized.clamp(0.0, 1.0);
//     final pitch = 1.0 + (normalized * 2.0);
//     print("Distance: $distance m | Volume: $volume | Pitch: $pitch");

//     await audioplayer.setVolume(volume);
//     await audioplayer.setPlaybackRate(pitch);
//     await audioplayer.play(AssetSource('audio/beep.wav'));
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Your Sight")),
//       body: Column(
//         children: [
//           if (_cameraController.value.isInitialized)
//             AspectRatio(
//               aspectRatio: _cameraController.value.aspectRatio,
//               child: CameraPreview(_cameraController),
//             ),
//           const SizedBox(height: 20),
//           SwitchListTile(
//             title: const Text("Lidar Active"),
//             value: lidarActive,
//             onChanged: (val) => setState(() => lidarActive = val),
//           ),
//         ],
//       ),
//     );
//   }
// }
