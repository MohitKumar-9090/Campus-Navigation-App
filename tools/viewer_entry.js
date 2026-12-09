// Bundle entry for the offline Three.js viewer.
// three.js ES modules are bundled into one classic script so the WebView can load
// assets/3d_viewer/vendor/three-bundle.min.js from file:// without a module server.
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';

window.CampusThree = { THREE, OrbitControls, GLTFLoader };
