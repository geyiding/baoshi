(()=>{var d0=Object.defineProperty;var bd=(n,e)=>{for(var t in e)d0(n,t,{get:e[t],enumerable:!0})};var of=0,Dh=1,af=2;var Zs=1,lf=2,Lr=3,xs=0,Wt=1,wn=2,$i=0,vs=1,Ci=2,Fh=3,Uh=4,cf=5;var js=100,hf=101,uf=102,df=103,ff=104,pf=200,mf=201,gf=202,xf=203,Oh=204,Bh=205,vf=206,_f=207,yf=208,Mf=209,bf=210,Sf=211,Ef=212,wf=213,Tf=214,Ga=0,Wa=1,Xa=2,Mr=3,qa=4,Ya=5,Ja=6,$a=7,kh=0,Af=1,Rf=2,jn=0,Do=1,Fo=2,Uo=3,Oo=4,Bo=5,ko=6,Ks=7;var zh=300,Qs=301,Nr=302,wl=303,Tl=304,Ei=1e3,Si=1001,Za=1002,jt=1003,Cf=1004;var zo=1005;var Xt=1006,Al=1007;var ui=1008;var zn=1009,Hh=1010,Vh=1011,Dr=1012,Rl=1013,xi=1014,Hn=1015,Qt=1016,Cl=1017,Pl=1018,er=1020,Gh=35902,Wh=35899,Xh=1021,qh=1022,Nn=1023,Vi=1026,Zi=1027,Il=1028,Ll=1029,_s=1030,Nl=1031;var Dl=1033,Ho=33776,Vo=33777,Go=33778,Wo=33779,Fl=35840,Ul=35841,Ol=35842,Bl=35843,kl=36196,zl=37492,Hl=37496,Vl=37488,Gl=37489,Xo=37490,Wl=37491,Xl=37808,ql=37809,Yl=37810,Jl=37811,$l=37812,Zl=37813,jl=37814,Kl=37815,Ql=37816,ec=37817,tc=37818,nc=37819,ic=37820,sc=37821,rc=36492,oc=36494,ac=36495,lc=36283,cc=36284,qo=36285,hc=36286;var uo=2300,ja=2301,Ha=2302,Sh=2303,Eh=2400,wh=2401,Th=2402;var Pf=3200;var uc=0,If=1,ji="",Vt="srgb",fo="srgb-linear",po="linear",vt="srgb";var Va=7680;var Lf=519,Nf=512,Df=513,Ff=514,Yh=515,Uf=516,Of=517,Jh=518,$h=519,Bf=35044,Zh=35048;var jh="300 es",ai=2e3,br=2001;function f0(n){for(let e=n.length-1;e>=0;--e)if(n[e]>=65535)return!0;return!1}function p0(n){return ArrayBuffer.isView(n)&&!(n instanceof DataView)}function mo(n){return document.createElementNS("http://www.w3.org/1999/xhtml",n)}function kf(){let n=mo("canvas");return n.style.display="block",n}var Sd={},Sr=null;function Kh(...n){let e="THREE."+n.shift();Sr?Sr("log",e,...n):console.log(e,...n)}function zf(n){let e=n[0];if(typeof e=="string"&&e.startsWith("TSL:")){let t=n[1];t&&t.isStackTrace?n[0]+=" "+t.getLocation():n[1]='Stack trace not available. Enable "THREE.Node.captureStackTrace" to capture stack traces.'}return n}function qe(...n){n=zf(n);let e="THREE."+n.shift();if(Sr)Sr("warn",e,...n);else{let t=n[0];t&&t.isStackTrace?console.warn(t.getError(e)):console.warn(e,...n)}}function je(...n){n=zf(n);let e="THREE."+n.shift();if(Sr)Sr("error",e,...n);else{let t=n[0];t&&t.isStackTrace?console.error(t.getError(e)):console.error(e,...n)}}function Hs(...n){let e=n.join(" ");e in Sd||(Sd[e]=!0,qe(...n))}function Hf(n,e,t){return new Promise(function(i,s){function r(){switch(n.clientWaitSync(e,n.SYNC_FLUSH_COMMANDS_BIT,0)){case n.WAIT_FAILED:s();break;case n.TIMEOUT_EXPIRED:setTimeout(r,t);break;default:i()}}setTimeout(r,t)})}var Vf={[Ga]:Ga,[Xa]:Ja,[qa]:qa,[Mr]:Ya,[Wa]:Wa,[Ja]:Xa,[$a]:$a,[Ya]:Mr},wi=class{addEventListener(e,t){this._listeners===void 0&&(this._listeners={});let i=this._listeners;i[e]===void 0&&(i[e]=[]),i[e].indexOf(t)===-1&&i[e].push(t)}hasEventListener(e,t){let i=this._listeners;return i===void 0?!1:i[e]!==void 0&&i[e].indexOf(t)!==-1}removeEventListener(e,t){let i=this._listeners;if(i===void 0)return;let s=i[e];if(s!==void 0){let r=s.indexOf(t);r!==-1&&s.splice(r,1)}}dispatchEvent(e){let t=this._listeners;if(t===void 0)return;let i=t[e.type];if(i!==void 0){e.target=this;let s=i.slice(0);for(let r=0,o=s.length;r<o;r++)s[r].call(this,e);e.target=null}}},Mn=["00","01","02","03","04","05","06","07","08","09","0a","0b","0c","0d","0e","0f","10","11","12","13","14","15","16","17","18","19","1a","1b","1c","1d","1e","1f","20","21","22","23","24","25","26","27","28","29","2a","2b","2c","2d","2e","2f","30","31","32","33","34","35","36","37","38","39","3a","3b","3c","3d","3e","3f","40","41","42","43","44","45","46","47","48","49","4a","4b","4c","4d","4e","4f","50","51","52","53","54","55","56","57","58","59","5a","5b","5c","5d","5e","5f","60","61","62","63","64","65","66","67","68","69","6a","6b","6c","6d","6e","6f","70","71","72","73","74","75","76","77","78","79","7a","7b","7c","7d","7e","7f","80","81","82","83","84","85","86","87","88","89","8a","8b","8c","8d","8e","8f","90","91","92","93","94","95","96","97","98","99","9a","9b","9c","9d","9e","9f","a0","a1","a2","a3","a4","a5","a6","a7","a8","a9","aa","ab","ac","ad","ae","af","b0","b1","b2","b3","b4","b5","b6","b7","b8","b9","ba","bb","bc","bd","be","bf","c0","c1","c2","c3","c4","c5","c6","c7","c8","c9","ca","cb","cc","cd","ce","cf","d0","d1","d2","d3","d4","d5","d6","d7","d8","d9","da","db","dc","dd","de","df","e0","e1","e2","e3","e4","e5","e6","e7","e8","e9","ea","eb","ec","ed","ee","ef","f0","f1","f2","f3","f4","f5","f6","f7","f8","f9","fa","fb","fc","fd","fe","ff"];var jc=Math.PI/180,go=180/Math.PI;function Yo(){let n=Math.random()*4294967295|0,e=Math.random()*4294967295|0,t=Math.random()*4294967295|0,i=Math.random()*4294967295|0;return(Mn[n&255]+Mn[n>>8&255]+Mn[n>>16&255]+Mn[n>>24&255]+"-"+Mn[e&255]+Mn[e>>8&255]+"-"+Mn[e>>16&15|64]+Mn[e>>24&255]+"-"+Mn[t&63|128]+Mn[t>>8&255]+"-"+Mn[t>>16&255]+Mn[t>>24&255]+Mn[i&255]+Mn[i>>8&255]+Mn[i>>16&255]+Mn[i>>24&255]).toLowerCase()}function lt(n,e,t){return Math.max(e,Math.min(t,n))}function m0(n,e){return(n%e+e)%e}function Kc(n,e,t){return(1-t)*n+t*e}function Gf(n){return Math.pow(2,Math.floor(Math.log(n)/Math.LN2))}function Qh(n){switch(n.constructor){case Uint32Array:return 4294967295;case Uint16Array:return 65535;case Uint8Array:case Uint8ClampedArray:return 255;case Int32Array:return 2147483647;case Int16Array:return 32767;case Int8Array:return 127;default:return}}function g0(n,e){if(e.constructor===Float32Array)return n;let t=Qh(e);if(t===void 0)throw new Error("THREE.MathUtils: Invalid component type.");return Math.max(n/t,-1)}function x0(n,e){if(e.constructor===Float32Array)return n;let t=Qh(e);if(t===void 0)throw new Error("THREE.MathUtils: Invalid component type.");return Math.round(n*t)}var ce=class{static{this.prototype.isVector2=!0}constructor(e=0,t=0){this.x=e,this.y=t}get width(){return this.x}set width(e){this.x=e}get height(){return this.y}set height(e){this.y=e}set(e,t){return this.x=e,this.y=t,this}setScalar(e){return this.x=e,this.y=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;default:throw new Error("THREE.Vector2: index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;default:throw new Error("THREE.Vector2: index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y)}copy(e){return this.x=e.x,this.y=e.y,this}add(e){return this.x+=e.x,this.y+=e.y,this}addScalar(e){return this.x+=e,this.y+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this}subScalar(e){return this.x-=e,this.y-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this}multiply(e){return this.x*=e.x,this.y*=e.y,this}multiplyScalar(e){return this.x*=e,this.y*=e,this}divide(e){return this.x/=e.x,this.y/=e.y,this}divideScalar(e){return this.multiplyScalar(1/e)}applyMatrix3(e){let t=this.x,i=this.y,s=e.elements;return this.x=s[0]*t+s[3]*i+s[6],this.y=s[1]*t+s[4]*i+s[7],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this}clamp(e,t){return this.x=lt(this.x,e.x,t.x),this.y=lt(this.y,e.y,t.y),this}clampScalar(e,t){return this.x=lt(this.x,e,t),this.y=lt(this.y,e,t),this}clampLength(e,t){let i=this.length();return this.divideScalar(i||1).multiplyScalar(lt(i,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this}negate(){return this.x=-this.x,this.y=-this.y,this}dot(e){return this.x*e.x+this.y*e.y}cross(e){return this.x*e.y-this.y*e.x}lengthSq(){return this.x*this.x+this.y*this.y}length(){return Math.sqrt(this.x*this.x+this.y*this.y)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)}normalize(){return this.divideScalar(this.length()||1)}angle(){return Math.atan2(-this.y,-this.x)+Math.PI}angleTo(e){let t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;let i=this.dot(e)/t;return Math.acos(lt(i,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){let t=this.x-e.x,i=this.y-e.y;return t*t+i*i}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this}lerpVectors(e,t,i){return this.x=e.x+(t.x-e.x)*i,this.y=e.y+(t.y-e.y)*i,this}equals(e){return e.x===this.x&&e.y===this.y}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this}rotateAround(e,t){let i=Math.cos(t),s=Math.sin(t),r=this.x-e.x,o=this.y-e.y;return this.x=r*i-o*s+e.x,this.y=r*s+o*i+e.y,this}random(){return this.x=Math.random(),this.y=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y}},Pt=class{constructor(e=0,t=0,i=0,s=1){this.isQuaternion=!0,this._x=e,this._y=t,this._z=i,this._w=s}static slerpFlat(e,t,i,s,r,o,a){let l=i[s+0],c=i[s+1],h=i[s+2],d=i[s+3],u=r[o+0],f=r[o+1],p=r[o+2],v=r[o+3];if(d!==v||l!==u||c!==f||h!==p){let g=l*u+c*f+h*p+d*v;g<0&&(u=-u,f=-f,p=-p,v=-v,g=-g);let m=1-a;if(g<.9995){let _=Math.acos(g),T=Math.sin(_);m=Math.sin(m*_)/T,a=Math.sin(a*_)/T,l=l*m+u*a,c=c*m+f*a,h=h*m+p*a,d=d*m+v*a}else{l=l*m+u*a,c=c*m+f*a,h=h*m+p*a,d=d*m+v*a;let _=1/Math.sqrt(l*l+c*c+h*h+d*d);l*=_,c*=_,h*=_,d*=_}}e[t]=l,e[t+1]=c,e[t+2]=h,e[t+3]=d}static multiplyQuaternionsFlat(e,t,i,s,r,o){let a=i[s],l=i[s+1],c=i[s+2],h=i[s+3],d=r[o],u=r[o+1],f=r[o+2],p=r[o+3];return e[t]=a*p+h*d+l*f-c*u,e[t+1]=l*p+h*u+c*d-a*f,e[t+2]=c*p+h*f+a*u-l*d,e[t+3]=h*p-a*d-l*u-c*f,e}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get w(){return this._w}set w(e){this._w=e,this._onChangeCallback()}set(e,t,i,s){return this._x=e,this._y=t,this._z=i,this._w=s,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._w)}copy(e){return this._x=e.x,this._y=e.y,this._z=e.z,this._w=e.w,this._onChangeCallback(),this}setFromEuler(e,t=!0){let i=e._x,s=e._y,r=e._z,o=e._order,a=Math.cos,l=Math.sin,c=a(i/2),h=a(s/2),d=a(r/2),u=l(i/2),f=l(s/2),p=l(r/2);switch(o){case"XYZ":this._x=u*h*d+c*f*p,this._y=c*f*d-u*h*p,this._z=c*h*p+u*f*d,this._w=c*h*d-u*f*p;break;case"YXZ":this._x=u*h*d+c*f*p,this._y=c*f*d-u*h*p,this._z=c*h*p-u*f*d,this._w=c*h*d+u*f*p;break;case"ZXY":this._x=u*h*d-c*f*p,this._y=c*f*d+u*h*p,this._z=c*h*p+u*f*d,this._w=c*h*d-u*f*p;break;case"ZYX":this._x=u*h*d-c*f*p,this._y=c*f*d+u*h*p,this._z=c*h*p-u*f*d,this._w=c*h*d+u*f*p;break;case"YZX":this._x=u*h*d+c*f*p,this._y=c*f*d+u*h*p,this._z=c*h*p-u*f*d,this._w=c*h*d-u*f*p;break;case"XZY":this._x=u*h*d-c*f*p,this._y=c*f*d-u*h*p,this._z=c*h*p+u*f*d,this._w=c*h*d+u*f*p;break;default:qe("Quaternion: .setFromEuler() encountered an unknown order: "+o)}return t===!0&&this._onChangeCallback(),this}setFromAxisAngle(e,t){let i=t/2,s=Math.sin(i);return this._x=e.x*s,this._y=e.y*s,this._z=e.z*s,this._w=Math.cos(i),this._onChangeCallback(),this}setFromRotationMatrix(e){let t=e.elements,i=t[0],s=t[4],r=t[8],o=t[1],a=t[5],l=t[9],c=t[2],h=t[6],d=t[10],u=i+a+d;if(u>0){let f=.5/Math.sqrt(u+1);this._w=.25/f,this._x=(h-l)*f,this._y=(r-c)*f,this._z=(o-s)*f}else if(i>a&&i>d){let f=2*Math.sqrt(1+i-a-d);this._w=(h-l)/f,this._x=.25*f,this._y=(s+o)/f,this._z=(r+c)/f}else if(a>d){let f=2*Math.sqrt(1+a-i-d);this._w=(r-c)/f,this._x=(s+o)/f,this._y=.25*f,this._z=(l+h)/f}else{let f=2*Math.sqrt(1+d-i-a);this._w=(o-s)/f,this._x=(r+c)/f,this._y=(l+h)/f,this._z=.25*f}return this._onChangeCallback(),this}setFromUnitVectors(e,t){let i=e.dot(t)+1;return i<1e-8?(i=0,Math.abs(e.x)>Math.abs(e.z)?(this._x=-e.y,this._y=e.x,this._z=0,this._w=i):(this._x=0,this._y=-e.z,this._z=e.y,this._w=i)):(this._x=e.y*t.z-e.z*t.y,this._y=e.z*t.x-e.x*t.z,this._z=e.x*t.y-e.y*t.x,this._w=i),this.normalize()}angleTo(e){return 2*Math.acos(Math.abs(lt(this.dot(e),-1,1)))}rotateTowards(e,t){let i=this.angleTo(e);if(i===0)return this;let s=Math.min(1,t/i);return this.slerp(e,s),this}identity(){return this.set(0,0,0,1)}invert(){return this.conjugate()}conjugate(){return this._x*=-1,this._y*=-1,this._z*=-1,this._onChangeCallback(),this}dot(e){return this._x*e._x+this._y*e._y+this._z*e._z+this._w*e._w}lengthSq(){return this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w}length(){return Math.sqrt(this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w)}normalize(){let e=this.length();return e===0?(this._x=0,this._y=0,this._z=0,this._w=1):(e=1/e,this._x=this._x*e,this._y=this._y*e,this._z=this._z*e,this._w=this._w*e),this._onChangeCallback(),this}multiply(e){return this.multiplyQuaternions(this,e)}premultiply(e){return this.multiplyQuaternions(e,this)}multiplyQuaternions(e,t){let i=e._x,s=e._y,r=e._z,o=e._w,a=t._x,l=t._y,c=t._z,h=t._w;return this._x=i*h+o*a+s*c-r*l,this._y=s*h+o*l+r*a-i*c,this._z=r*h+o*c+i*l-s*a,this._w=o*h-i*a-s*l-r*c,this._onChangeCallback(),this}slerp(e,t){let i=e._x,s=e._y,r=e._z,o=e._w,a=this.dot(e);a<0&&(i=-i,s=-s,r=-r,o=-o,a=-a);let l=1-t;if(a<.9995){let c=Math.acos(a),h=Math.sin(c);l=Math.sin(l*c)/h,t=Math.sin(t*c)/h,this._x=this._x*l+i*t,this._y=this._y*l+s*t,this._z=this._z*l+r*t,this._w=this._w*l+o*t,this._onChangeCallback()}else this._x=this._x*l+i*t,this._y=this._y*l+s*t,this._z=this._z*l+r*t,this._w=this._w*l+o*t,this.normalize();return this}slerpQuaternions(e,t,i){return this.copy(e).slerp(t,i)}random(){let e=2*Math.PI*Math.random(),t=2*Math.PI*Math.random(),i=Math.random(),s=Math.sqrt(1-i),r=Math.sqrt(i);return this.set(s*Math.sin(e),s*Math.cos(e),r*Math.sin(t),r*Math.cos(t))}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._w===this._w}fromArray(e,t=0){return this._x=e[t],this._y=e[t+1],this._z=e[t+2],this._w=e[t+3],this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._w,e}fromBufferAttribute(e,t){return this._x=e.getX(t),this._y=e.getY(t),this._z=e.getZ(t),this._w=e.getW(t),this._onChangeCallback(),this}toJSON(){return this.toArray()}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._w}},M=class{static{this.prototype.isVector3=!0}constructor(e=0,t=0,i=0){this.x=e,this.y=t,this.z=i}set(e,t,i){return i===void 0&&(i=this.z),this.x=e,this.y=t,this.z=i,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;default:throw new Error("THREE.Vector3: index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;default:throw new Error("THREE.Vector3: index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y,this.z)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this}multiplyVectors(e,t){return this.x=e.x*t.x,this.y=e.y*t.y,this.z=e.z*t.z,this}applyEuler(e){return this.applyQuaternion(Ed.setFromEuler(e))}applyAxisAngle(e,t){return this.applyQuaternion(Ed.setFromAxisAngle(e,t))}applyMatrix3(e){let t=this.x,i=this.y,s=this.z,r=e.elements;return this.x=r[0]*t+r[3]*i+r[6]*s,this.y=r[1]*t+r[4]*i+r[7]*s,this.z=r[2]*t+r[5]*i+r[8]*s,this}applyNormalMatrix(e){return this.applyMatrix3(e).normalize()}applyMatrix4(e){let t=this.x,i=this.y,s=this.z,r=e.elements,o=1/(r[3]*t+r[7]*i+r[11]*s+r[15]);return this.x=(r[0]*t+r[4]*i+r[8]*s+r[12])*o,this.y=(r[1]*t+r[5]*i+r[9]*s+r[13])*o,this.z=(r[2]*t+r[6]*i+r[10]*s+r[14])*o,this}applyQuaternion(e){let t=this.x,i=this.y,s=this.z,r=e.x,o=e.y,a=e.z,l=e.w,c=2*(o*s-a*i),h=2*(a*t-r*s),d=2*(r*i-o*t);return this.x=t+l*c+o*d-a*h,this.y=i+l*h+a*c-r*d,this.z=s+l*d+r*h-o*c,this}project(e){return this.applyMatrix4(e.matrixWorldInverse).applyMatrix4(e.projectionMatrix)}unproject(e){return this.applyMatrix4(e.projectionMatrixInverse).applyMatrix4(e.matrixWorld)}transformDirection(e){let t=this.x,i=this.y,s=this.z,r=e.elements;return this.x=r[0]*t+r[4]*i+r[8]*s,this.y=r[1]*t+r[5]*i+r[9]*s,this.z=r[2]*t+r[6]*i+r[10]*s,this.normalize()}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this}divideScalar(e){return this.multiplyScalar(1/e)}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this}clamp(e,t){return this.x=lt(this.x,e.x,t.x),this.y=lt(this.y,e.y,t.y),this.z=lt(this.z,e.z,t.z),this}clampScalar(e,t){return this.x=lt(this.x,e,t),this.y=lt(this.y,e,t),this.z=lt(this.z,e,t),this}clampLength(e,t){let i=this.length();return this.divideScalar(i||1).multiplyScalar(lt(i,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this}lerpVectors(e,t,i){return this.x=e.x+(t.x-e.x)*i,this.y=e.y+(t.y-e.y)*i,this.z=e.z+(t.z-e.z)*i,this}cross(e){return this.crossVectors(this,e)}crossVectors(e,t){let i=e.x,s=e.y,r=e.z,o=t.x,a=t.y,l=t.z;return this.x=s*l-r*a,this.y=r*o-i*l,this.z=i*a-s*o,this}projectOnVector(e){let t=e.lengthSq();if(t===0)return this.set(0,0,0);let i=e.dot(this)/t;return this.copy(e).multiplyScalar(i)}projectOnPlane(e){return Qc.copy(this).projectOnVector(e),this.sub(Qc)}reflect(e){return this.sub(Qc.copy(e).multiplyScalar(2*this.dot(e)))}angleTo(e){let t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;let i=this.dot(e)/t;return Math.acos(lt(i,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){let t=this.x-e.x,i=this.y-e.y,s=this.z-e.z;return t*t+i*i+s*s}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)+Math.abs(this.z-e.z)}setFromSpherical(e){return this.setFromSphericalCoords(e.radius,e.phi,e.theta)}setFromSphericalCoords(e,t,i){let s=Math.sin(t)*e;return this.x=s*Math.sin(i),this.y=Math.cos(t)*e,this.z=s*Math.cos(i),this}setFromCylindrical(e){return this.setFromCylindricalCoords(e.radius,e.theta,e.y)}setFromCylindricalCoords(e,t,i){return this.x=e*Math.sin(t),this.y=i,this.z=e*Math.cos(t),this}setFromMatrixPosition(e){let t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this}setFromMatrixScale(e){let t=this.setFromMatrixColumn(e,0).length(),i=this.setFromMatrixColumn(e,1).length(),s=this.setFromMatrixColumn(e,2).length();return this.x=t,this.y=i,this.z=s,this}setFromMatrixColumn(e,t){return this.fromArray(e.elements,t*4)}setFromMatrix3Column(e,t){return this.fromArray(e.elements,t*3)}setFromEuler(e){return this.x=e._x,this.y=e._y,this.z=e._z,this}setFromColor(e){return this.x=e.r,this.y=e.g,this.z=e.b,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this}randomDirection(){let e=Math.random()*Math.PI*2,t=Math.random()*2-1,i=Math.sqrt(1-t*t);return this.x=i*Math.cos(e),this.y=t,this.z=i*Math.sin(e),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z}},Qc=new M,Ed=new Pt,Ye=class{static{this.prototype.isMatrix3=!0}constructor(e,t,i,s,r,o,a,l,c){this.elements=[1,0,0,0,1,0,0,0,1],e!==void 0&&this.set(e,t,i,s,r,o,a,l,c)}set(e,t,i,s,r,o,a,l,c){let h=this.elements;return h[0]=e,h[1]=s,h[2]=a,h[3]=t,h[4]=r,h[5]=l,h[6]=i,h[7]=o,h[8]=c,this}identity(){return this.set(1,0,0,0,1,0,0,0,1),this}copy(e){let t=this.elements,i=e.elements;return t[0]=i[0],t[1]=i[1],t[2]=i[2],t[3]=i[3],t[4]=i[4],t[5]=i[5],t[6]=i[6],t[7]=i[7],t[8]=i[8],this}extractBasis(e,t,i){return e.setFromMatrix3Column(this,0),t.setFromMatrix3Column(this,1),i.setFromMatrix3Column(this,2),this}setFromMatrix4(e){let t=e.elements;return this.set(t[0],t[4],t[8],t[1],t[5],t[9],t[2],t[6],t[10]),this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){let i=e.elements,s=t.elements,r=this.elements,o=i[0],a=i[3],l=i[6],c=i[1],h=i[4],d=i[7],u=i[2],f=i[5],p=i[8],v=s[0],g=s[3],m=s[6],_=s[1],T=s[4],y=s[7],A=s[2],w=s[5],x=s[8];return r[0]=o*v+a*_+l*A,r[3]=o*g+a*T+l*w,r[6]=o*m+a*y+l*x,r[1]=c*v+h*_+d*A,r[4]=c*g+h*T+d*w,r[7]=c*m+h*y+d*x,r[2]=u*v+f*_+p*A,r[5]=u*g+f*T+p*w,r[8]=u*m+f*y+p*x,this}multiplyScalar(e){let t=this.elements;return t[0]*=e,t[3]*=e,t[6]*=e,t[1]*=e,t[4]*=e,t[7]*=e,t[2]*=e,t[5]*=e,t[8]*=e,this}determinant(){let e=this.elements,t=e[0],i=e[1],s=e[2],r=e[3],o=e[4],a=e[5],l=e[6],c=e[7],h=e[8];return t*o*h-t*a*c-i*r*h+i*a*l+s*r*c-s*o*l}invert(){let e=this.elements,t=e[0],i=e[1],s=e[2],r=e[3],o=e[4],a=e[5],l=e[6],c=e[7],h=e[8],d=h*o-a*c,u=a*l-h*r,f=c*r-o*l,p=t*d+i*u+s*f;if(p===0)return this.set(0,0,0,0,0,0,0,0,0);let v=1/p;return e[0]=d*v,e[1]=(s*c-h*i)*v,e[2]=(a*i-s*o)*v,e[3]=u*v,e[4]=(h*t-s*l)*v,e[5]=(s*r-a*t)*v,e[6]=f*v,e[7]=(i*l-c*t)*v,e[8]=(o*t-i*r)*v,this}transpose(){let e,t=this.elements;return e=t[1],t[1]=t[3],t[3]=e,e=t[2],t[2]=t[6],t[6]=e,e=t[5],t[5]=t[7],t[7]=e,this}getNormalMatrix(e){return this.setFromMatrix4(e).invert().transpose()}transposeIntoArray(e){let t=this.elements;return e[0]=t[0],e[1]=t[3],e[2]=t[6],e[3]=t[1],e[4]=t[4],e[5]=t[7],e[6]=t[2],e[7]=t[5],e[8]=t[8],this}setUvTransform(e,t,i,s,r,o,a){let l=Math.cos(r),c=Math.sin(r);return this.set(i*l,i*c,-i*(l*o+c*a)+o+e,-s*c,s*l,-s*(-c*o+l*a)+a+t,0,0,1),this}scale(e,t){return Hs("Matrix3: .scale() is deprecated. Use .makeScale() instead."),this.premultiply(eh.makeScale(e,t)),this}rotate(e){return Hs("Matrix3: .rotate() is deprecated. Use .makeRotation() instead."),this.premultiply(eh.makeRotation(-e)),this}translate(e,t){return Hs("Matrix3: .translate() is deprecated. Use .makeTranslation() instead."),this.premultiply(eh.makeTranslation(e,t)),this}makeTranslation(e,t){return e.isVector2?this.set(1,0,e.x,0,1,e.y,0,0,1):this.set(1,0,e,0,1,t,0,0,1),this}makeRotation(e){let t=Math.cos(e),i=Math.sin(e);return this.set(t,-i,0,i,t,0,0,0,1),this}makeScale(e,t){return this.set(e,0,0,0,t,0,0,0,1),this}equals(e){let t=this.elements,i=e.elements;for(let s=0;s<9;s++)if(t[s]!==i[s])return!1;return!0}fromArray(e,t=0){for(let i=0;i<9;i++)this.elements[i]=e[i+t];return this}toArray(e=[],t=0){let i=this.elements;return e[t]=i[0],e[t+1]=i[1],e[t+2]=i[2],e[t+3]=i[3],e[t+4]=i[4],e[t+5]=i[5],e[t+6]=i[6],e[t+7]=i[7],e[t+8]=i[8],e}clone(){return new this.constructor().fromArray(this.elements)}},eh=new Ye,wd=new Ye().set(.4123908,.3575843,.1804808,.212639,.7151687,.0721923,.0193308,.1191948,.9505322),Td=new Ye().set(3.2409699,-1.5373832,-.4986108,-.9692436,1.8759675,.0415551,.0556301,-.203977,1.0569715);function v0(){let n={enabled:!0,workingColorSpace:fo,spaces:{},convert:function(s,r,o){return this.enabled===!1||r===o||!r||!o||(this.spaces[r].transfer===vt&&(s.r=Hi(s.r),s.g=Hi(s.g),s.b=Hi(s.b)),this.spaces[r].primaries!==this.spaces[o].primaries&&(s.applyMatrix3(this.spaces[r].toXYZ),s.applyMatrix3(this.spaces[o].fromXYZ)),this.spaces[o].transfer===vt&&(s.r=yr(s.r),s.g=yr(s.g),s.b=yr(s.b))),s},workingToColorSpace:function(s,r){return this.convert(s,this.workingColorSpace,r)},colorSpaceToWorking:function(s,r){return this.convert(s,r,this.workingColorSpace)},getPrimaries:function(s){return this.spaces[s].primaries},getTransfer:function(s){return s===ji?po:this.spaces[s].transfer},getToneMappingMode:function(s){return this.spaces[s].outputColorSpaceConfig.toneMappingMode||"standard"},getLuminanceCoefficients:function(s,r=this.workingColorSpace){return s.fromArray(this.spaces[r].luminanceCoefficients)},define:function(s){Object.assign(this.spaces,s)},_getMatrix:function(s,r,o){return s.copy(this.spaces[o].fromXYZ).multiply(this.spaces[r].toXYZ)},_getDrawingBufferColorSpace:function(s){return this.spaces[s].outputColorSpaceConfig.drawingBufferColorSpace},_getUnpackColorSpace:function(s=this.workingColorSpace){return this.spaces[s].workingColorSpaceConfig.unpackColorSpace}},e=[.64,.33,.3,.6,.15,.06],t=[.2126,.7152,.0722],i=[.3127,.329];return n.define({[fo]:{primaries:e,whitePoint:i,transfer:po,toXYZ:wd,fromXYZ:Td,luminanceCoefficients:t,workingColorSpaceConfig:{unpackColorSpace:Vt},outputColorSpaceConfig:{drawingBufferColorSpace:Vt}},[Vt]:{primaries:e,whitePoint:i,transfer:vt,toXYZ:wd,fromXYZ:Td,luminanceCoefficients:t,outputColorSpaceConfig:{drawingBufferColorSpace:Vt}}}),n}var ht=v0();function Hi(n){return n<.04045?n*.0773993808:Math.pow(n*.9478672986+.0521327014,2.4)}function yr(n){return n<.0031308?n*12.92:1.055*Math.pow(n,.41666)-.055}var or,Ka=class{static getDataURL(e,t="image/png"){if(/^data:/i.test(e.src)||typeof HTMLCanvasElement>"u")return e.src;let i;if(e instanceof HTMLCanvasElement)i=e;else{or===void 0&&(or=mo("canvas")),or.width=e.width,or.height=e.height;let s=or.getContext("2d");e instanceof ImageData?s.putImageData(e,0,0):s.drawImage(e,0,0,e.width,e.height),i=or}return i.toDataURL(t)}static sRGBToLinear(e){if(typeof HTMLImageElement<"u"&&e instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&e instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&e instanceof ImageBitmap){let t=mo("canvas");t.width=e.width,t.height=e.height;let i=t.getContext("2d");i.drawImage(e,0,0,e.width,e.height);let s=i.getImageData(0,0,e.width,e.height),r=s.data;for(let o=0;o<r.length;o++)r[o]=Hi(r[o]/255)*255;return i.putImageData(s,0,0),t}else if(e.data){let t=e.data.slice(0);for(let i=0;i<t.length;i++)t instanceof Uint8Array||t instanceof Uint8ClampedArray?t[i]=Math.floor(Hi(t[i]/255)*255):t[i]=Hi(t[i]);return{data:t,width:e.width,height:e.height}}else return qe("ImageUtils.sRGBToLinear(): Unsupported image type. No color space conversion applied."),e}},_0=0,Er=class{constructor(e=null){this.isTextureSource=!0,Object.defineProperty(this,"id",{value:_0++}),this.uuid=Yo(),this.data=e,this.dataReady=!0,this.version=0}getSize(e){let t=this.data;return typeof HTMLVideoElement<"u"&&t instanceof HTMLVideoElement?e.set(t.videoWidth,t.videoHeight,0):typeof VideoFrame<"u"&&t instanceof VideoFrame?e.set(t.displayWidth,t.displayHeight,0):t!==null?e.set(t.width||0,t.height||0,t.depth||0):e.set(0,0,0),e}set needsUpdate(e){e===!0&&this.version++}toJSON(e){let t=e===void 0||typeof e=="string";if(!t&&e.images[this.uuid]!==void 0)return e.images[this.uuid];let i={uuid:this.uuid,url:""},s=this.data;if(s!==null){let r;if(Array.isArray(s)){r=[];for(let o=0,a=s.length;o<a;o++)s[o].isDataTexture?r.push(th(s[o].image)):r.push(th(s[o]))}else r=th(s);i.url=r}return t||(e.images[this.uuid]=i),i}};function th(n){return typeof HTMLImageElement<"u"&&n instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&n instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&n instanceof ImageBitmap?Ka.getDataURL(n):n.data?{data:Array.from(n.data),width:n.width,height:n.height,type:n.data.constructor.name}:(qe("Texture: Unable to serialize Texture."),{})}var y0=0,nh=new M,Ln=class n extends wi{constructor(e=n.DEFAULT_IMAGE,t=n.DEFAULT_MAPPING,i=Si,s=Si,r=Xt,o=ui,a=Nn,l=zn,c=n.DEFAULT_ANISOTROPY,h=ji){super(),this.isTexture=!0,Object.defineProperty(this,"id",{value:y0++}),this.uuid=Yo(),this.name="",this.source=new Er(e),this.mipmaps=[],this.mapping=t,this.channel=0,this.wrapS=i,this.wrapT=s,this.magFilter=r,this.minFilter=o,this.anisotropy=c,this.format=a,this.internalFormat=null,this.type=l,this.offset=new ce(0,0),this.repeat=new ce(1,1),this.center=new ce(0,0),this.rotation=0,this.matrixAutoUpdate=!0,this.matrix=new Ye,this.generateMipmaps=!0,this.mipmapsAutoUpdate=!0,this.premultiplyAlpha=!1,this.flipY=!0,this.unpackAlignment=4,this.colorSpace=h,this.userData={},this.updateRanges=[],this.version=0,this.onUpdate=null,this.renderTarget=null,this.isRenderTargetTexture=!1,this.isArrayTexture=!!(e&&e.depth&&e.depth>1),this.pmremVersion=0,this.isPMREMTexture=!1,this.normalized=!1}get width(){return this.source.getSize(nh).x}get height(){return this.source.getSize(nh).y}get depth(){return this.source.getSize(nh).z}get image(){return this.source.data}set image(e){this.source.data=e}updateMatrix(){this.matrix.setUvTransform(this.offset.x,this.offset.y,this.repeat.x,this.repeat.y,this.rotation,this.center.x,this.center.y)}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}clone(){return new this.constructor().copy(this)}copy(e){return this.name=e.name,this.source=e.source,this.mipmaps=e.mipmaps.slice(0),this.mapping=e.mapping,this.channel=e.channel,this.wrapS=e.wrapS,this.wrapT=e.wrapT,this.magFilter=e.magFilter,this.minFilter=e.minFilter,this.anisotropy=e.anisotropy,this.format=e.format,this.internalFormat=e.internalFormat,this.type=e.type,this.normalized=e.normalized,this.offset.copy(e.offset),this.repeat.copy(e.repeat),this.center.copy(e.center),this.rotation=e.rotation,this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrix.copy(e.matrix),this.generateMipmaps=e.generateMipmaps,this.mipmapsAutoUpdate=e.mipmapsAutoUpdate,this.premultiplyAlpha=e.premultiplyAlpha,this.flipY=e.flipY,this.unpackAlignment=e.unpackAlignment,this.colorSpace=e.colorSpace,this.renderTarget=e.renderTarget,this.isRenderTargetTexture=e.isRenderTargetTexture,this.isPMREMTexture=e.isPMREMTexture,this.isArrayTexture=e.isArrayTexture,this.userData=JSON.parse(JSON.stringify(e.userData)),this.needsUpdate=!0,this}setValues(e){for(let t in e){let i=e[t];if(i===void 0){qe(`Texture.setValues(): parameter '${t}' has value of undefined.`);continue}let s=this[t];if(s===void 0){qe(`Texture.setValues(): property '${t}' does not exist.`);continue}s&&i&&s.isVector2&&i.isVector2||s&&i&&s.isVector3&&i.isVector3||s&&i&&s.isMatrix3&&i.isMatrix3?s.copy(i):this[t]=i}}toJSON(e){let t=e===void 0||typeof e=="string";if(!t&&e.textures[this.uuid]!==void 0)return e.textures[this.uuid];let i={metadata:{version:4.7,type:"Texture",generator:"Texture.toJSON"},uuid:this.uuid,name:this.name,image:this.source.toJSON(e).uuid,mapping:this.mapping,channel:this.channel,repeat:[this.repeat.x,this.repeat.y],offset:[this.offset.x,this.offset.y],center:[this.center.x,this.center.y],rotation:this.rotation,wrap:[this.wrapS,this.wrapT],format:this.format,internalFormat:this.internalFormat,type:this.type,normalized:this.normalized,colorSpace:this.colorSpace,minFilter:this.minFilter,magFilter:this.magFilter,anisotropy:this.anisotropy,flipY:this.flipY,generateMipmaps:this.generateMipmaps,mipmapsAutoUpdate:this.mipmapsAutoUpdate,premultiplyAlpha:this.premultiplyAlpha,unpackAlignment:this.unpackAlignment};return Object.keys(this.userData).length>0&&(i.userData=this.userData),t||(e.textures[this.uuid]=i),i}dispose(){this.dispatchEvent({type:"dispose"})}transformUv(e){if(this.mapping!==zh)return e;if(e.applyMatrix3(this.matrix),e.x<0||e.x>1)switch(this.wrapS){case Ei:e.x=e.x-Math.floor(e.x);break;case Si:e.x=e.x<0?0:1;break;case Za:Math.abs(Math.floor(e.x)%2)===1?e.x=Math.ceil(e.x)-e.x:e.x=e.x-Math.floor(e.x);break}if(e.y<0||e.y>1)switch(this.wrapT){case Ei:e.y=e.y-Math.floor(e.y);break;case Si:e.y=e.y<0?0:1;break;case Za:Math.abs(Math.floor(e.y)%2)===1?e.y=Math.ceil(e.y)-e.y:e.y=e.y-Math.floor(e.y);break}return this.flipY&&(e.y=1-e.y),e}set needsUpdate(e){e===!0&&(this.version++,this.source.needsUpdate=!0)}set needsPMREMUpdate(e){e===!0&&this.pmremVersion++}};Ln.DEFAULT_IMAGE=null;Ln.DEFAULT_MAPPING=zh;Ln.DEFAULT_ANISOTROPY=1;var ct=class{static{this.prototype.isVector4=!0}constructor(e=0,t=0,i=0,s=1){this.x=e,this.y=t,this.z=i,this.w=s}get width(){return this.z}set width(e){this.z=e}get height(){return this.w}set height(e){this.w=e}set(e,t,i,s){return this.x=e,this.y=t,this.z=i,this.w=s,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this.w=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setW(e){return this.w=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;case 3:this.w=t;break;default:throw new Error("THREE.Vector4: index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;case 3:return this.w;default:throw new Error("THREE.Vector4: index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y,this.z,this.w)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this.w=e.w!==void 0?e.w:1,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this.w+=e.w,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this.w+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this.w=e.w+t.w,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this.w+=e.w*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this.w-=e.w,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this.w-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this.w=e.w-t.w,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this.w*=e.w,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this.w*=e,this}applyMatrix4(e){let t=this.x,i=this.y,s=this.z,r=this.w,o=e.elements;return this.x=o[0]*t+o[4]*i+o[8]*s+o[12]*r,this.y=o[1]*t+o[5]*i+o[9]*s+o[13]*r,this.z=o[2]*t+o[6]*i+o[10]*s+o[14]*r,this.w=o[3]*t+o[7]*i+o[11]*s+o[15]*r,this}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this.w/=e.w,this}divideScalar(e){return this.multiplyScalar(1/e)}setAxisAngleFromQuaternion(e){this.w=2*Math.acos(e.w);let t=Math.sqrt(1-e.w*e.w);return t<1e-4?(this.x=1,this.y=0,this.z=0):(this.x=e.x/t,this.y=e.y/t,this.z=e.z/t),this}setAxisAngleFromRotationMatrix(e){let t,i,s,r,l=e.elements,c=l[0],h=l[4],d=l[8],u=l[1],f=l[5],p=l[9],v=l[2],g=l[6],m=l[10];if(Math.abs(h-u)<.01&&Math.abs(d-v)<.01&&Math.abs(p-g)<.01){if(Math.abs(h+u)<.1&&Math.abs(d+v)<.1&&Math.abs(p+g)<.1&&Math.abs(c+f+m-3)<.1)return this.set(1,0,0,0),this;t=Math.PI;let T=(c+1)/2,y=(f+1)/2,A=(m+1)/2,w=(h+u)/4,x=(d+v)/4,b=(p+g)/4;return T>y&&T>A?T<.01?(i=0,s=.707106781,r=.707106781):(i=Math.sqrt(T),s=w/i,r=x/i):y>A?y<.01?(i=.707106781,s=0,r=.707106781):(s=Math.sqrt(y),i=w/s,r=b/s):A<.01?(i=.707106781,s=.707106781,r=0):(r=Math.sqrt(A),i=x/r,s=b/r),this.set(i,s,r,t),this}let _=Math.sqrt((g-p)*(g-p)+(d-v)*(d-v)+(u-h)*(u-h));return Math.abs(_)<.001&&(_=1),this.x=(g-p)/_,this.y=(d-v)/_,this.z=(u-h)/_,this.w=Math.acos((c+f+m-1)/2),this}setFromMatrixPosition(e){let t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this.w=t[15],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this.w=Math.min(this.w,e.w),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this.w=Math.max(this.w,e.w),this}clamp(e,t){return this.x=lt(this.x,e.x,t.x),this.y=lt(this.y,e.y,t.y),this.z=lt(this.z,e.z,t.z),this.w=lt(this.w,e.w,t.w),this}clampScalar(e,t){return this.x=lt(this.x,e,t),this.y=lt(this.y,e,t),this.z=lt(this.z,e,t),this.w=lt(this.w,e,t),this}clampLength(e,t){let i=this.length();return this.divideScalar(i||1).multiplyScalar(lt(i,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this.w=Math.floor(this.w),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this.w=Math.ceil(this.w),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this.w=Math.round(this.w),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this.w=Math.trunc(this.w),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this.w=-this.w,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z+this.w*e.w}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)+Math.abs(this.w)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this.w+=(e.w-this.w)*t,this}lerpVectors(e,t,i){return this.x=e.x+(t.x-e.x)*i,this.y=e.y+(t.y-e.y)*i,this.z=e.z+(t.z-e.z)*i,this.w=e.w+(t.w-e.w)*i,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z&&e.w===this.w}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this.w=e[t+3],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e[t+3]=this.w,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this.w=e.getW(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this.w=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z,yield this.w}},Qa=class extends wi{constructor(e=1,t=1,i={}){super(),i=Object.assign({generateMipmaps:!1,internalFormat:null,minFilter:Xt,depthBuffer:!0,stencilBuffer:!1,resolveColorBuffer:!0,resolveDepthBuffer:!0,resolveStencilBuffer:!0,storeMultisampledColorBuffer:!0,storeMultisampledDepthBuffer:!0,storeMultisampledStencilBuffer:!0,depthTexture:null,samples:0,count:1,depth:1,multiview:!1,useArrayDepthTexture:!1},i),this.isRenderTarget=!0,this.width=e,this.height=t,this.depth=i.depth,this.scissor=new ct(0,0,e,t),this.scissorTest=!1,this.viewport=new ct(0,0,e,t),this.textures=[];let s=i.count;for(let r=0;r<s;r++)this.textures[r]=new Ln({width:e,height:t,depth:i.depth}),this.textures[r].isRenderTargetTexture=!0,this.textures[r].renderTarget=this;this._setTextureOptions(i),this.depthBuffer=i.depthBuffer,this.stencilBuffer=i.stencilBuffer,this.resolveColorBuffer=i.resolveColorBuffer,this.resolveDepthBuffer=i.resolveDepthBuffer,this.resolveStencilBuffer=i.resolveStencilBuffer,this.storeMultisampledColorBuffer=i.storeMultisampledColorBuffer,this.storeMultisampledDepthBuffer=i.storeMultisampledDepthBuffer,this.storeMultisampledStencilBuffer=i.storeMultisampledStencilBuffer,this._depthTexture=null,this.depthTexture=i.depthTexture,this.samples=i.samples,this.multiview=i.multiview,this.useArrayDepthTexture=i.useArrayDepthTexture}_setTextureOptions(e={}){let t={minFilter:Xt,generateMipmaps:!1,flipY:!1,internalFormat:null};e.mapping!==void 0&&(t.mapping=e.mapping),e.wrapS!==void 0&&(t.wrapS=e.wrapS),e.wrapT!==void 0&&(t.wrapT=e.wrapT),e.wrapR!==void 0&&(t.wrapR=e.wrapR),e.magFilter!==void 0&&(t.magFilter=e.magFilter),e.minFilter!==void 0&&(t.minFilter=e.minFilter),e.format!==void 0&&(t.format=e.format),e.type!==void 0&&(t.type=e.type),e.anisotropy!==void 0&&(t.anisotropy=e.anisotropy),e.colorSpace!==void 0&&(t.colorSpace=e.colorSpace),e.flipY!==void 0&&(t.flipY=e.flipY),e.generateMipmaps!==void 0&&(t.generateMipmaps=e.generateMipmaps),e.mipmapsAutoUpdate!==void 0&&(t.mipmapsAutoUpdate=e.mipmapsAutoUpdate),e.internalFormat!==void 0&&(t.internalFormat=e.internalFormat);for(let i=0;i<this.textures.length;i++)this.textures[i].setValues(t)}get texture(){return this.textures[0]}set texture(e){this.textures[0]=e}set depthTexture(e){this._depthTexture!==null&&this._depthTexture.renderTarget===this&&(this._depthTexture.renderTarget=null),e!==null&&e.renderTarget===null&&(e.renderTarget=this),this._depthTexture=e}get depthTexture(){return this._depthTexture}setSize(e,t,i=1){if(this.width!==e||this.height!==t||this.depth!==i){this.width=e,this.height=t,this.depth=i;for(let s=0,r=this.textures.length;s<r;s++)this.textures[s].image.width=e,this.textures[s].image.height=t,this.textures[s].image.depth=i,this.textures[s].isData3DTexture!==!0&&(this.textures[s].isArrayTexture=this.textures[s].image.depth>1);this.dispose()}this.viewport.set(0,0,e,t),this.scissor.set(0,0,e,t)}clone(){return new this.constructor().copy(this)}copy(e){this.width=e.width,this.height=e.height,this.depth=e.depth,this.scissor.copy(e.scissor),this.scissorTest=e.scissorTest,this.viewport.copy(e.viewport),this.textures.length=0;for(let t=0,i=e.textures.length;t<i;t++){this.textures[t]=e.textures[t].clone(),this.textures[t].isRenderTargetTexture=!0,this.textures[t].renderTarget=this;let s=Object.assign({},e.textures[t].image);this.textures[t].source=new Er(s)}if(this.depthBuffer=e.depthBuffer,this.stencilBuffer=e.stencilBuffer,this.resolveColorBuffer=e.resolveColorBuffer,this.resolveDepthBuffer=e.resolveDepthBuffer,this.resolveStencilBuffer=e.resolveStencilBuffer,this.storeMultisampledColorBuffer=e.storeMultisampledColorBuffer,this.storeMultisampledDepthBuffer=e.storeMultisampledDepthBuffer,this.storeMultisampledStencilBuffer=e.storeMultisampledStencilBuffer,e.depthTexture!==null)if(e.depthTexture.renderTarget===e){let t=e.depthTexture.clone();t.renderTarget=null,this.depthTexture=t}else this.depthTexture=e.depthTexture;else this.depthTexture=null;return this.samples=e.samples,this.multiview=e.multiview,this.useArrayDepthTexture=e.useArrayDepthTexture,this}dispose(){this.dispatchEvent({type:"dispose"})}},sn=class extends Qa{constructor(e=1,t=1,i={}){super(e,t,i),this.isWebGLRenderTarget=!0}},xo=class extends Ln{constructor(e=null,t=1,i=1,s=1){super(null),this.isDataArrayTexture=!0,this.image={data:e,width:t,height:i,depth:s},this.magFilter=jt,this.minFilter=jt,this.wrapR=Si,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1,this.layerUpdates=new Set}copy(e){return super.copy(e),this.wrapR=e.wrapR,this}addLayerUpdate(e){this.layerUpdates.add(e)}clearLayerUpdates(){this.layerUpdates.clear()}};var el=class extends Ln{constructor(e=null,t=1,i=1,s=1){super(null),this.isData3DTexture=!0,this.image={data:e,width:t,height:i,depth:s},this.magFilter=jt,this.minFilter=jt,this.wrapR=Si,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}copy(e){return super.copy(e),this.wrapR=e.wrapR,this}};var Ce=class n{static{this.prototype.isMatrix4=!0}constructor(e,t,i,s,r,o,a,l,c,h,d,u,f,p,v,g){this.elements=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],e!==void 0&&this.set(e,t,i,s,r,o,a,l,c,h,d,u,f,p,v,g)}set(e,t,i,s,r,o,a,l,c,h,d,u,f,p,v,g){let m=this.elements;return m[0]=e,m[4]=t,m[8]=i,m[12]=s,m[1]=r,m[5]=o,m[9]=a,m[13]=l,m[2]=c,m[6]=h,m[10]=d,m[14]=u,m[3]=f,m[7]=p,m[11]=v,m[15]=g,this}identity(){return this.set(1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1),this}clone(){return new n().fromArray(this.elements)}copy(e){let t=this.elements,i=e.elements;return t[0]=i[0],t[1]=i[1],t[2]=i[2],t[3]=i[3],t[4]=i[4],t[5]=i[5],t[6]=i[6],t[7]=i[7],t[8]=i[8],t[9]=i[9],t[10]=i[10],t[11]=i[11],t[12]=i[12],t[13]=i[13],t[14]=i[14],t[15]=i[15],this}copyPosition(e){let t=this.elements,i=e.elements;return t[12]=i[12],t[13]=i[13],t[14]=i[14],this}setFromMatrix3(e){let t=e.elements;return this.set(t[0],t[3],t[6],0,t[1],t[4],t[7],0,t[2],t[5],t[8],0,0,0,0,1),this}extractBasis(e,t,i){return this.determinantAffine()===0?(e.set(1,0,0),t.set(0,1,0),i.set(0,0,1),this):(e.setFromMatrixColumn(this,0),t.setFromMatrixColumn(this,1),i.setFromMatrixColumn(this,2),this)}makeBasis(e,t,i){return this.set(e.x,t.x,i.x,0,e.y,t.y,i.y,0,e.z,t.z,i.z,0,0,0,0,1),this}extractRotation(e){if(e.determinantAffine()===0)return this.identity();let t=this.elements,i=e.elements,s=1/ar.setFromMatrixColumn(e,0).length(),r=1/ar.setFromMatrixColumn(e,1).length(),o=1/ar.setFromMatrixColumn(e,2).length();return t[0]=i[0]*s,t[1]=i[1]*s,t[2]=i[2]*s,t[3]=0,t[4]=i[4]*r,t[5]=i[5]*r,t[6]=i[6]*r,t[7]=0,t[8]=i[8]*o,t[9]=i[9]*o,t[10]=i[10]*o,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromEuler(e){let t=this.elements,i=e.x,s=e.y,r=e.z,o=Math.cos(i),a=Math.sin(i),l=Math.cos(s),c=Math.sin(s),h=Math.cos(r),d=Math.sin(r);if(e.order==="XYZ"){let u=o*h,f=o*d,p=a*h,v=a*d;t[0]=l*h,t[4]=-l*d,t[8]=c,t[1]=f+p*c,t[5]=u-v*c,t[9]=-a*l,t[2]=v-u*c,t[6]=p+f*c,t[10]=o*l}else if(e.order==="YXZ"){let u=l*h,f=l*d,p=c*h,v=c*d;t[0]=u+v*a,t[4]=p*a-f,t[8]=o*c,t[1]=o*d,t[5]=o*h,t[9]=-a,t[2]=f*a-p,t[6]=v+u*a,t[10]=o*l}else if(e.order==="ZXY"){let u=l*h,f=l*d,p=c*h,v=c*d;t[0]=u-v*a,t[4]=-o*d,t[8]=p+f*a,t[1]=f+p*a,t[5]=o*h,t[9]=v-u*a,t[2]=-o*c,t[6]=a,t[10]=o*l}else if(e.order==="ZYX"){let u=o*h,f=o*d,p=a*h,v=a*d;t[0]=l*h,t[4]=p*c-f,t[8]=u*c+v,t[1]=l*d,t[5]=v*c+u,t[9]=f*c-p,t[2]=-c,t[6]=a*l,t[10]=o*l}else if(e.order==="YZX"){let u=o*l,f=o*c,p=a*l,v=a*c;t[0]=l*h,t[4]=v-u*d,t[8]=p*d+f,t[1]=d,t[5]=o*h,t[9]=-a*h,t[2]=-c*h,t[6]=f*d+p,t[10]=u-v*d}else if(e.order==="XZY"){let u=o*l,f=o*c,p=a*l,v=a*c;t[0]=l*h,t[4]=-d,t[8]=c*h,t[1]=u*d+v,t[5]=o*h,t[9]=f*d-p,t[2]=p*d-f,t[6]=a*h,t[10]=v*d+u}return t[3]=0,t[7]=0,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromQuaternion(e){return this.compose(M0,e,b0)}lookAt(e,t,i){let s=this.elements;return Wn.subVectors(e,t),Wn.lengthSq()===0&&(Wn.z=1),Wn.normalize(),rs.crossVectors(i,Wn),rs.lengthSq()===0&&(Math.abs(i.z)===1?Wn.x+=1e-4:Wn.z+=1e-4,Wn.normalize(),rs.crossVectors(i,Wn)),rs.normalize(),ga.crossVectors(Wn,rs),s[0]=rs.x,s[4]=ga.x,s[8]=Wn.x,s[1]=rs.y,s[5]=ga.y,s[9]=Wn.y,s[2]=rs.z,s[6]=ga.z,s[10]=Wn.z,this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){let i=e.elements,s=t.elements,r=this.elements,o=i[0],a=i[4],l=i[8],c=i[12],h=i[1],d=i[5],u=i[9],f=i[13],p=i[2],v=i[6],g=i[10],m=i[14],_=i[3],T=i[7],y=i[11],A=i[15],w=s[0],x=s[4],b=s[8],L=s[12],P=s[1],U=s[5],k=s[9],W=s[13],I=s[2],X=s[6],J=s[10],q=s[14],re=s[3],Z=s[7],ne=s[11],oe=s[15];return r[0]=o*w+a*P+l*I+c*re,r[4]=o*x+a*U+l*X+c*Z,r[8]=o*b+a*k+l*J+c*ne,r[12]=o*L+a*W+l*q+c*oe,r[1]=h*w+d*P+u*I+f*re,r[5]=h*x+d*U+u*X+f*Z,r[9]=h*b+d*k+u*J+f*ne,r[13]=h*L+d*W+u*q+f*oe,r[2]=p*w+v*P+g*I+m*re,r[6]=p*x+v*U+g*X+m*Z,r[10]=p*b+v*k+g*J+m*ne,r[14]=p*L+v*W+g*q+m*oe,r[3]=_*w+T*P+y*I+A*re,r[7]=_*x+T*U+y*X+A*Z,r[11]=_*b+T*k+y*J+A*ne,r[15]=_*L+T*W+y*q+A*oe,this}multiplyScalar(e){let t=this.elements;return t[0]*=e,t[4]*=e,t[8]*=e,t[12]*=e,t[1]*=e,t[5]*=e,t[9]*=e,t[13]*=e,t[2]*=e,t[6]*=e,t[10]*=e,t[14]*=e,t[3]*=e,t[7]*=e,t[11]*=e,t[15]*=e,this}determinant(){let e=this.elements,t=e[0],i=e[4],s=e[8],r=e[12],o=e[1],a=e[5],l=e[9],c=e[13],h=e[2],d=e[6],u=e[10],f=e[14],p=e[3],v=e[7],g=e[11],m=e[15],_=l*f-c*u,T=a*f-c*d,y=a*u-l*d,A=o*f-c*h,w=o*u-l*h,x=o*d-a*h;return t*(v*_-g*T+m*y)-i*(p*_-g*A+m*w)+s*(p*T-v*A+m*x)-r*(p*y-v*w+g*x)}determinantAffine(){let e=this.elements,t=e[0],i=e[4],s=e[8],r=e[1],o=e[5],a=e[9],l=e[2],c=e[6],h=e[10];return t*(o*h-a*c)-i*(r*h-a*l)+s*(r*c-o*l)}transpose(){let e=this.elements,t;return t=e[1],e[1]=e[4],e[4]=t,t=e[2],e[2]=e[8],e[8]=t,t=e[6],e[6]=e[9],e[9]=t,t=e[3],e[3]=e[12],e[12]=t,t=e[7],e[7]=e[13],e[13]=t,t=e[11],e[11]=e[14],e[14]=t,this}setPosition(e,t,i){let s=this.elements;return e.isVector3?(s[12]=e.x,s[13]=e.y,s[14]=e.z):(s[12]=e,s[13]=t,s[14]=i),this}invert(){let e=this.elements,t=e[0],i=e[1],s=e[2],r=e[3],o=e[4],a=e[5],l=e[6],c=e[7],h=e[8],d=e[9],u=e[10],f=e[11],p=e[12],v=e[13],g=e[14],m=e[15],_=t*a-i*o,T=t*l-s*o,y=t*c-r*o,A=i*l-s*a,w=i*c-r*a,x=s*c-r*l,b=h*v-d*p,L=h*g-u*p,P=h*m-f*p,U=d*g-u*v,k=d*m-f*v,W=u*m-f*g,I=_*W-T*k+y*U+A*P-w*L+x*b;if(I===0)return this.set(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);let X=1/I;return e[0]=(a*W-l*k+c*U)*X,e[1]=(s*k-i*W-r*U)*X,e[2]=(v*x-g*w+m*A)*X,e[3]=(u*w-d*x-f*A)*X,e[4]=(l*P-o*W-c*L)*X,e[5]=(t*W-s*P+r*L)*X,e[6]=(g*y-p*x-m*T)*X,e[7]=(h*x-u*y+f*T)*X,e[8]=(o*k-a*P+c*b)*X,e[9]=(i*P-t*k-r*b)*X,e[10]=(p*w-v*y+m*_)*X,e[11]=(d*y-h*w-f*_)*X,e[12]=(a*L-o*U-l*b)*X,e[13]=(t*U-i*L+s*b)*X,e[14]=(v*T-p*A-g*_)*X,e[15]=(h*A-d*T+u*_)*X,this}scale(e){let t=this.elements,i=e.x,s=e.y,r=e.z;return t[0]*=i,t[4]*=s,t[8]*=r,t[1]*=i,t[5]*=s,t[9]*=r,t[2]*=i,t[6]*=s,t[10]*=r,t[3]*=i,t[7]*=s,t[11]*=r,this}getMaxScaleOnAxis(){let e=this.elements,t=e[0]*e[0]+e[1]*e[1]+e[2]*e[2],i=e[4]*e[4]+e[5]*e[5]+e[6]*e[6],s=e[8]*e[8]+e[9]*e[9]+e[10]*e[10];return Math.sqrt(Math.max(t,i,s))}makeTranslation(e,t,i){return e.isVector3?this.set(1,0,0,e.x,0,1,0,e.y,0,0,1,e.z,0,0,0,1):this.set(1,0,0,e,0,1,0,t,0,0,1,i,0,0,0,1),this}makeRotationX(e){let t=Math.cos(e),i=Math.sin(e);return this.set(1,0,0,0,0,t,-i,0,0,i,t,0,0,0,0,1),this}makeRotationY(e){let t=Math.cos(e),i=Math.sin(e);return this.set(t,0,i,0,0,1,0,0,-i,0,t,0,0,0,0,1),this}makeRotationZ(e){let t=Math.cos(e),i=Math.sin(e);return this.set(t,-i,0,0,i,t,0,0,0,0,1,0,0,0,0,1),this}makeRotationAxis(e,t){let i=Math.cos(t),s=Math.sin(t),r=1-i,o=e.x,a=e.y,l=e.z,c=r*o,h=r*a;return this.set(c*o+i,c*a-s*l,c*l+s*a,0,c*a+s*l,h*a+i,h*l-s*o,0,c*l-s*a,h*l+s*o,r*l*l+i,0,0,0,0,1),this}makeScale(e,t,i){return this.set(e,0,0,0,0,t,0,0,0,0,i,0,0,0,0,1),this}makeShear(e,t,i,s,r,o){return this.set(1,i,r,0,e,1,o,0,t,s,1,0,0,0,0,1),this}compose(e,t,i){let s=this.elements,r=t._x,o=t._y,a=t._z,l=t._w,c=r+r,h=o+o,d=a+a,u=r*c,f=r*h,p=r*d,v=o*h,g=o*d,m=a*d,_=l*c,T=l*h,y=l*d,A=i.x,w=i.y,x=i.z;return s[0]=(1-(v+m))*A,s[1]=(f+y)*A,s[2]=(p-T)*A,s[3]=0,s[4]=(f-y)*w,s[5]=(1-(u+m))*w,s[6]=(g+_)*w,s[7]=0,s[8]=(p+T)*x,s[9]=(g-_)*x,s[10]=(1-(u+v))*x,s[11]=0,s[12]=e.x,s[13]=e.y,s[14]=e.z,s[15]=1,this}decompose(e,t,i){let s=this.elements;e.x=s[12],e.y=s[13],e.z=s[14];let r=this.determinantAffine();if(r===0)return i.set(1,1,1),t.identity(),this;let o=ar.set(s[0],s[1],s[2]).length(),a=ar.set(s[4],s[5],s[6]).length(),l=ar.set(s[8],s[9],s[10]).length();r<0&&(o=-o),pi.copy(this);let c=1/o,h=1/a,d=1/l;return pi.elements[0]*=c,pi.elements[1]*=c,pi.elements[2]*=c,pi.elements[4]*=h,pi.elements[5]*=h,pi.elements[6]*=h,pi.elements[8]*=d,pi.elements[9]*=d,pi.elements[10]*=d,t.setFromRotationMatrix(pi),i.x=o,i.y=a,i.z=l,this}makePerspective(e,t,i,s,r,o,a=ai,l=!1){let c=this.elements,h=2*r/(t-e),d=2*r/(i-s),u=(t+e)/(t-e),f=(i+s)/(i-s),p,v;if(l)p=r/(o-r),v=o*r/(o-r);else if(a===ai)p=-(o+r)/(o-r),v=-2*o*r/(o-r);else if(a===br)p=-o/(o-r),v=-o*r/(o-r);else throw new Error("THREE.Matrix4.makePerspective(): Invalid coordinate system: "+a);return c[0]=h,c[4]=0,c[8]=u,c[12]=0,c[1]=0,c[5]=d,c[9]=f,c[13]=0,c[2]=0,c[6]=0,c[10]=p,c[14]=v,c[3]=0,c[7]=0,c[11]=-1,c[15]=0,this}makeOrthographic(e,t,i,s,r,o,a=ai,l=!1){let c=this.elements,h=2/(t-e),d=2/(i-s),u=-(t+e)/(t-e),f=-(i+s)/(i-s),p,v;if(l)p=1/(o-r),v=o/(o-r);else if(a===ai)p=-2/(o-r),v=-(o+r)/(o-r);else if(a===br)p=-1/(o-r),v=-r/(o-r);else throw new Error("THREE.Matrix4.makeOrthographic(): Invalid coordinate system: "+a);return c[0]=h,c[4]=0,c[8]=0,c[12]=u,c[1]=0,c[5]=d,c[9]=0,c[13]=f,c[2]=0,c[6]=0,c[10]=p,c[14]=v,c[3]=0,c[7]=0,c[11]=0,c[15]=1,this}equals(e){let t=this.elements,i=e.elements;for(let s=0;s<16;s++)if(t[s]!==i[s])return!1;return!0}fromArray(e,t=0){for(let i=0;i<16;i++)this.elements[i]=e[i+t];return this}toArray(e=[],t=0){let i=this.elements;return e[t]=i[0],e[t+1]=i[1],e[t+2]=i[2],e[t+3]=i[3],e[t+4]=i[4],e[t+5]=i[5],e[t+6]=i[6],e[t+7]=i[7],e[t+8]=i[8],e[t+9]=i[9],e[t+10]=i[10],e[t+11]=i[11],e[t+12]=i[12],e[t+13]=i[13],e[t+14]=i[14],e[t+15]=i[15],e}},ar=new M,pi=new Ce,M0=new M(0,0,0),b0=new M(1,1,1),rs=new M,ga=new M,Wn=new M,Ad=new Ce,Rd=new Pt,Gt=class n{constructor(e=0,t=0,i=0,s=n.DEFAULT_ORDER){this.isEuler=!0,this._x=e,this._y=t,this._z=i,this._order=s}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get order(){return this._order}set order(e){this._order=e,this._onChangeCallback()}set(e,t,i,s=this._order){return this._x=e,this._y=t,this._z=i,this._order=s,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._order)}copy(e){return this._x=e._x,this._y=e._y,this._z=e._z,this._order=e._order,this._onChangeCallback(),this}setFromRotationMatrix(e,t=this._order,i=!0){let s=e.elements,r=s[0],o=s[4],a=s[8],l=s[1],c=s[5],h=s[9],d=s[2],u=s[6],f=s[10];switch(t){case"XYZ":this._y=Math.asin(lt(a,-1,1)),Math.abs(a)<.9999999?(this._x=Math.atan2(-h,f),this._z=Math.atan2(-o,r)):(this._x=Math.atan2(u,c),this._z=0);break;case"YXZ":this._x=Math.asin(-lt(h,-1,1)),Math.abs(h)<.9999999?(this._y=Math.atan2(a,f),this._z=Math.atan2(l,c)):(this._y=Math.atan2(-d,r),this._z=0);break;case"ZXY":this._x=Math.asin(lt(u,-1,1)),Math.abs(u)<.9999999?(this._y=Math.atan2(-d,f),this._z=Math.atan2(-o,c)):(this._y=0,this._z=Math.atan2(l,r));break;case"ZYX":this._y=Math.asin(-lt(d,-1,1)),Math.abs(d)<.9999999?(this._x=Math.atan2(u,f),this._z=Math.atan2(l,r)):(this._x=0,this._z=Math.atan2(-o,c));break;case"YZX":this._z=Math.asin(lt(l,-1,1)),Math.abs(l)<.9999999?(this._x=Math.atan2(-h,c),this._y=Math.atan2(-d,r)):(this._x=0,this._y=Math.atan2(a,f));break;case"XZY":this._z=Math.asin(-lt(o,-1,1)),Math.abs(o)<.9999999?(this._x=Math.atan2(u,c),this._y=Math.atan2(a,r)):(this._x=Math.atan2(-h,f),this._y=0);break;default:qe("Euler: .setFromRotationMatrix() encountered an unknown order: "+t)}return this._order=t,i===!0&&this._onChangeCallback(),this}setFromQuaternion(e,t,i){return Ad.makeRotationFromQuaternion(e),this.setFromRotationMatrix(Ad,t,i)}setFromVector3(e,t=this._order){return this.set(e.x,e.y,e.z,t)}reorder(e){return Rd.setFromEuler(this),this.setFromQuaternion(Rd,e)}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._order===this._order}fromArray(e){return this._x=e[0],this._y=e[1],this._z=e[2],e[3]!==void 0&&(this._order=e[3]),this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._order,e}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._order}};Gt.DEFAULT_ORDER="XYZ";var wr=class{constructor(){this.mask=1}set(e){this.mask=(1<<e|0)>>>0}enable(e){this.mask|=1<<e|0}enableAll(){this.mask=-1}toggle(e){this.mask^=1<<e|0}disable(e){this.mask&=~(1<<e|0)}disableAll(){this.mask=0}test(e){return(this.mask&e.mask)!==0}isEnabled(e){return(this.mask&(1<<e|0))!==0}},S0=0,Cd=new M,lr=new Pt,Ui=new Ce,xa=new M,no=new M,E0=new M,w0=new Pt,Pd=new M(1,0,0),Id=new M(0,1,0),Ld=new M(0,0,1),Nd={type:"added"},T0={type:"removed"},cr={type:"childadded",child:null},ih={type:"childremoved",child:null},Kt=class n extends wi{constructor(){super(),this.isObject3D=!0,Object.defineProperty(this,"id",{value:S0++}),this.uuid=Yo(),this.name="",this.type="Object3D",this.parent=null,this.children=[],this.up=n.DEFAULT_UP.clone();let e=new M,t=new Gt,i=new Pt,s=new M(1,1,1);function r(){i.setFromEuler(t,!1)}function o(){t.setFromQuaternion(i,void 0,!1)}t._onChange(r),i._onChange(o),Object.defineProperties(this,{position:{configurable:!0,enumerable:!0,value:e},rotation:{configurable:!0,enumerable:!0,value:t},quaternion:{configurable:!0,enumerable:!0,value:i},scale:{configurable:!0,enumerable:!0,value:s},modelViewMatrix:{value:new Ce},normalMatrix:{value:new Ye}}),this.matrix=new Ce,this.matrixWorld=new Ce,this.matrixAutoUpdate=n.DEFAULT_MATRIX_AUTO_UPDATE,this.matrixWorldAutoUpdate=n.DEFAULT_MATRIX_WORLD_AUTO_UPDATE,this.matrixWorldNeedsUpdate=!1,this.layers=new wr,this.visible=!0,this.castShadow=!1,this.receiveShadow=!1,this.frustumCulled=!0,this.renderOrder=0,this.animations=[],this.customDepthMaterial=void 0,this.customDistanceMaterial=void 0,this.static=!1,this.userData={},this.pivot=null}onBeforeShadow(){}onAfterShadow(){}onBeforeRender(){}onAfterRender(){}applyMatrix4(e){this.matrixAutoUpdate&&this.updateMatrix(),this.matrix.premultiply(e),this.matrix.decompose(this.position,this.quaternion,this.scale),this.pivot!==null&&this.position.copy(this.pivot).applyMatrix4(this.matrix).sub(this.pivot)}applyQuaternion(e){return this.quaternion.premultiply(e),this}setRotationFromAxisAngle(e,t){this.quaternion.setFromAxisAngle(e,t)}setRotationFromEuler(e){this.quaternion.setFromEuler(e,!0)}setRotationFromMatrix(e){this.quaternion.setFromRotationMatrix(e)}setRotationFromQuaternion(e){this.quaternion.copy(e)}rotateOnAxis(e,t){return lr.setFromAxisAngle(e,t),this.quaternion.multiply(lr),this}rotateOnWorldAxis(e,t){return lr.setFromAxisAngle(e,t),this.quaternion.premultiply(lr),this}rotateX(e){return this.rotateOnAxis(Pd,e)}rotateY(e){return this.rotateOnAxis(Id,e)}rotateZ(e){return this.rotateOnAxis(Ld,e)}translateOnAxis(e,t){return Cd.copy(e).applyQuaternion(this.quaternion),this.position.add(Cd.multiplyScalar(t)),this}translateX(e){return this.translateOnAxis(Pd,e)}translateY(e){return this.translateOnAxis(Id,e)}translateZ(e){return this.translateOnAxis(Ld,e)}localToWorld(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(this.matrixWorld)}worldToLocal(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(Ui.copy(this.matrixWorld).invert())}lookAt(e,t,i){e.isVector3?xa.copy(e):xa.set(e,t,i);let s=this.parent;this.updateWorldMatrix(!0,!1),no.setFromMatrixPosition(this.matrixWorld),this.isCamera||this.isLight?Ui.lookAt(no,xa,this.up):Ui.lookAt(xa,no,this.up),this.quaternion.setFromRotationMatrix(Ui),s&&(Ui.extractRotation(s.matrixWorld),lr.setFromRotationMatrix(Ui),this.quaternion.premultiply(lr.invert()))}add(e){if(arguments.length>1){for(let t=0;t<arguments.length;t++)this.add(arguments[t]);return this}return e===this?(je("Object3D.add: object can't be added as a child of itself.",e),this):(e&&e.isObject3D?(e.removeFromParent(),e.parent=this,this.children.push(e),e.dispatchEvent(Nd),cr.child=e,this.dispatchEvent(cr),cr.child=null):je("Object3D.add: object not an instance of THREE.Object3D.",e),this)}remove(e){if(arguments.length>1){for(let i=0;i<arguments.length;i++)this.remove(arguments[i]);return this}let t=this.children.indexOf(e);return t!==-1&&(e.parent=null,this.children.splice(t,1),e.dispatchEvent(T0),ih.child=e,this.dispatchEvent(ih),ih.child=null),this}removeFromParent(){let e=this.parent;return e!==null&&e.remove(this),this}clear(){return this.remove(...this.children)}attach(e){return this.updateWorldMatrix(!0,!1),Ui.copy(this.matrixWorld).invert(),e.parent!==null&&(e.parent.updateWorldMatrix(!0,!1),Ui.multiply(e.parent.matrixWorld)),e.applyMatrix4(Ui),e.removeFromParent(),e.parent=this,this.children.push(e),e.updateWorldMatrix(!1,!0),e.dispatchEvent(Nd),cr.child=e,this.dispatchEvent(cr),cr.child=null,this}getObjectById(e){return this.getObjectByProperty("id",e)}getObjectByName(e){return this.getObjectByProperty("name",e)}getObjectByProperty(e,t){if(this[e]===t)return this;for(let i=0,s=this.children.length;i<s;i++){let o=this.children[i].getObjectByProperty(e,t);if(o!==void 0)return o}}getObjectsByProperty(e,t,i=[]){this[e]===t&&i.push(this);let s=this.children;for(let r=0,o=s.length;r<o;r++)s[r].getObjectsByProperty(e,t,i);return i}getWorldPosition(e){return this.updateWorldMatrix(!0,!1),e.setFromMatrixPosition(this.matrixWorld)}getWorldQuaternion(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(no,e,E0),e}getWorldScale(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(no,w0,e),e}getWorldDirection(e){this.updateWorldMatrix(!0,!1);let t=this.matrixWorld.elements;return e.set(t[8],t[9],t[10]).normalize()}raycast(){}intersectsFrustum(){return!0}traverse(e){e(this);let t=this.children;for(let i=0,s=t.length;i<s;i++)t[i].traverse(e)}traverseVisible(e){if(this.visible===!1)return;e(this);let t=this.children;for(let i=0,s=t.length;i<s;i++)t[i].traverseVisible(e)}traverseAncestors(e){let t=this.parent;t!==null&&(e(t),t.traverseAncestors(e))}updateMatrix(){this.matrix.compose(this.position,this.quaternion,this.scale);let e=this.pivot;if(e!==null){let t=e.x,i=e.y,s=e.z,r=this.matrix.elements;r[12]+=t-r[0]*t-r[4]*i-r[8]*s,r[13]+=i-r[1]*t-r[5]*i-r[9]*s,r[14]+=s-r[2]*t-r[6]*i-r[10]*s}this.matrixWorldNeedsUpdate=!0}updateMatrixWorld(e){this.matrixAutoUpdate&&this.updateMatrix(),(this.matrixWorldNeedsUpdate||e)&&(this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),this.matrixWorldNeedsUpdate=!1,e=!0);let t=this.children;for(let i=0,s=t.length;i<s;i++)t[i].updateMatrixWorld(e)}updateWorldMatrix(e,t,i=!1){let s=this.parent;if(e===!0&&s!==null&&s.updateWorldMatrix(!0,!1),this.matrixAutoUpdate&&this.updateMatrix(),(this.matrixWorldNeedsUpdate||i)&&(this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),this.matrixWorldNeedsUpdate=!1,i=!0),t===!0){let r=this.children;for(let o=0,a=r.length;o<a;o++)r[o].updateWorldMatrix(!1,!0,i)}}toJSON(e){let t=e===void 0||typeof e=="string",i={};t&&(e={geometries:{},materials:{},textures:{},images:{},shapes:{},skeletons:{},animations:{},nodes:{}},i.metadata={version:4.7,type:"Object",generator:"Object3D.toJSON"});let s={};s.uuid=this.uuid,s.type=this.type,s.name=this.name,s.castShadow=this.castShadow,s.receiveShadow=this.receiveShadow,s.visible=this.visible,s.frustumCulled=this.frustumCulled,s.renderOrder=this.renderOrder,s.static=this.static,s.matrixAutoUpdate=this.matrixAutoUpdate,Object.keys(this.userData).length>0&&(s.userData=this.userData),s.layers=this.layers.mask,s.matrix=this.matrix.toArray(),s.up=this.up.toArray(),this.pivot!==null&&(s.pivot=this.pivot.toArray()),this.morphTargetDictionary!==void 0&&(s.morphTargetDictionary=Object.assign({},this.morphTargetDictionary)),this.morphTargetInfluences!==void 0&&(s.morphTargetInfluences=this.morphTargetInfluences.slice()),this.isInstancedMesh&&(s.type="InstancedMesh",s.count=this.count,s.instanceMatrix=this.instanceMatrix.toJSON(),this.instanceColor!==null&&(s.instanceColor=this.instanceColor.toJSON())),this.isBatchedMesh&&(s.type="BatchedMesh",s.perObjectFrustumCulled=this.perObjectFrustumCulled,s.sortObjects=this.sortObjects,s.drawRanges=this._drawRanges,s.reservedRanges=this._reservedRanges,s.geometryInfo=this._geometryInfo.map(a=>({...a,boundingBox:a.boundingBox?a.boundingBox.toJSON():void 0,boundingSphere:a.boundingSphere?a.boundingSphere.toJSON():void 0})),s.instanceInfo=this._instanceInfo.map(a=>({...a})),s.availableInstanceIds=this._availableInstanceIds.slice(),s.availableGeometryIds=this._availableGeometryIds.slice(),s.nextIndexStart=this._nextIndexStart,s.nextVertexStart=this._nextVertexStart,s.geometryCount=this._geometryCount,s.maxInstanceCount=this._maxInstanceCount,s.maxVertexCount=this._maxVertexCount,s.maxIndexCount=this._maxIndexCount,s.geometryInitialized=this._geometryInitialized,s.matricesTexture=this._matricesTexture.toJSON(e),s.indirectTexture=this._indirectTexture.toJSON(e),this._colorsTexture!==null&&(s.colorsTexture=this._colorsTexture.toJSON(e)),this.boundingSphere!==null&&(s.boundingSphere=this.boundingSphere.toJSON()),this.boundingBox!==null&&(s.boundingBox=this.boundingBox.toJSON()));function r(a,l){return a[l.uuid]===void 0&&(a[l.uuid]=l.toJSON(e)),l.uuid}if(this.isScene)this.background&&(this.background.isColor?s.background=this.background.toJSON():this.background.isTexture&&(s.background=this.background.toJSON(e).uuid)),this.environment&&this.environment.isTexture&&this.environment.isRenderTargetTexture!==!0&&(s.environment=this.environment.toJSON(e).uuid);else if(this.isMesh||this.isLine||this.isPoints){s.geometry=r(e.geometries,this.geometry);let a=this.geometry.parameters;if(a!==void 0&&a.shapes!==void 0){let l=a.shapes;if(Array.isArray(l))for(let c=0,h=l.length;c<h;c++){let d=l[c];r(e.shapes,d)}else r(e.shapes,l)}}if(this.isSkinnedMesh&&(s.bindMode=this.bindMode,s.bindMatrix=this.bindMatrix.toArray(),this.skeleton!==void 0&&(r(e.skeletons,this.skeleton),s.skeleton=this.skeleton.uuid)),this.material!==void 0)if(Array.isArray(this.material)){let a=[];for(let l=0,c=this.material.length;l<c;l++)a.push(r(e.materials,this.material[l]));s.material=a}else s.material=r(e.materials,this.material);if(this.children.length>0){s.children=[];for(let a=0;a<this.children.length;a++)s.children.push(this.children[a].toJSON(e).object)}if(this.animations.length>0){s.animations=[];for(let a=0;a<this.animations.length;a++){let l=this.animations[a];s.animations.push(r(e.animations,l))}}if(t){let a=o(e.geometries),l=o(e.materials),c=o(e.textures),h=o(e.images),d=o(e.shapes),u=o(e.skeletons),f=o(e.animations),p=o(e.nodes);a.length>0&&(i.geometries=a),l.length>0&&(i.materials=l),c.length>0&&(i.textures=c),h.length>0&&(i.images=h),d.length>0&&(i.shapes=d),u.length>0&&(i.skeletons=u),f.length>0&&(i.animations=f),p.length>0&&(i.nodes=p)}return i.object=s,i;function o(a){let l=[];for(let c in a){let h=a[c];delete h.metadata,l.push(h)}return l}}clone(e){return new this.constructor().copy(this,e)}copy(e,t=!0){if(this.name=e.name,this.up.copy(e.up),this.position.copy(e.position),this.rotation.order=e.rotation.order,this.quaternion.copy(e.quaternion),this.scale.copy(e.scale),this.pivot=e.pivot!==null?e.pivot.clone():null,this.matrix.copy(e.matrix),this.matrixWorld.copy(e.matrixWorld),this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrixWorldAutoUpdate=e.matrixWorldAutoUpdate,this.matrixWorldNeedsUpdate=e.matrixWorldNeedsUpdate,this.layers.mask=e.layers.mask,this.visible=e.visible,this.castShadow=e.castShadow,this.receiveShadow=e.receiveShadow,this.frustumCulled=e.frustumCulled,this.renderOrder=e.renderOrder,this.static=e.static,this.animations=e.animations.slice(),this.userData=JSON.parse(JSON.stringify(e.userData)),t===!0)for(let i=0;i<e.children.length;i++){let s=e.children[i];this.add(s.clone())}return this}dispose(){this.dispatchEvent({type:"dispose"})}};Kt.DEFAULT_UP=new M(0,1,0);Kt.DEFAULT_MATRIX_AUTO_UPDATE=!0;Kt.DEFAULT_MATRIX_WORLD_AUTO_UPDATE=!0;var Ze=class extends Kt{constructor(){super(),this.isGroup=!0,this.type="Group"}},A0={type:"move"},Tr=class{constructor(){this._targetRay=null,this._grip=null,this._hand=null}getHandSpace(){return this._hand===null&&(this._hand=new Ze,this._hand.matrixAutoUpdate=!1,this._hand.visible=!1,this._hand.joints={},this._hand.inputState={pinching:!1}),this._hand}getTargetRaySpace(){return this._targetRay===null&&(this._targetRay=new Ze,this._targetRay.matrixAutoUpdate=!1,this._targetRay.visible=!1,this._targetRay.hasLinearVelocity=!1,this._targetRay.linearVelocity=new M,this._targetRay.hasAngularVelocity=!1,this._targetRay.angularVelocity=new M),this._targetRay}getGripSpace(){return this._grip===null&&(this._grip=new Ze,this._grip.matrixAutoUpdate=!1,this._grip.visible=!1,this._grip.hasLinearVelocity=!1,this._grip.linearVelocity=new M,this._grip.hasAngularVelocity=!1,this._grip.angularVelocity=new M,this._grip.eventsEnabled=!1),this._grip}dispatchEvent(e){return this._targetRay!==null&&this._targetRay.dispatchEvent(e),this._grip!==null&&this._grip.dispatchEvent(e),this._hand!==null&&this._hand.dispatchEvent(e),this}connect(e){if(e&&e.hand){let t=this._hand;if(t)for(let i of e.hand.values())this._getHandJoint(t,i)}return this.dispatchEvent({type:"connected",data:e}),this}disconnect(e){return this.dispatchEvent({type:"disconnected",data:e}),this._targetRay!==null&&(this._targetRay.visible=!1),this._grip!==null&&(this._grip.visible=!1),this._hand!==null&&(this._hand.visible=!1),this}update(e,t,i){let s=null,r=null,o=null,a=this._targetRay,l=this._grip,c=this._hand;if(e&&t.session.visibilityState!=="visible-blurred"){if(c&&e.hand){o=!0;for(let v of e.hand.values()){let g=t.getJointPose(v,i),m=this._getHandJoint(c,v);g!==null&&(m.matrix.fromArray(g.transform.matrix),m.matrix.decompose(m.position,m.quaternion,m.scale),m.matrixWorldNeedsUpdate=!0,m.jointRadius=g.radius),m.visible=g!==null}let h=c.joints["index-finger-tip"],d=c.joints["thumb-tip"],u=h.position.distanceTo(d.position),f=.02,p=.005;c.inputState.pinching&&u>f+p?(c.inputState.pinching=!1,this.dispatchEvent({type:"pinchend",handedness:e.handedness,target:this})):!c.inputState.pinching&&u<=f-p&&(c.inputState.pinching=!0,this.dispatchEvent({type:"pinchstart",handedness:e.handedness,target:this}))}else l!==null&&e.gripSpace&&(r=t.getPose(e.gripSpace,i),r!==null&&(l.matrix.fromArray(r.transform.matrix),l.matrix.decompose(l.position,l.quaternion,l.scale),l.matrixWorldNeedsUpdate=!0,r.linearVelocity?(l.hasLinearVelocity=!0,l.linearVelocity.copy(r.linearVelocity)):l.hasLinearVelocity=!1,r.angularVelocity?(l.hasAngularVelocity=!0,l.angularVelocity.copy(r.angularVelocity)):l.hasAngularVelocity=!1,l.eventsEnabled&&l.dispatchEvent({type:"gripUpdated",data:e,target:this})));a!==null&&(s=t.getPose(e.targetRaySpace,i),s===null&&r!==null&&(s=r),s!==null&&(a.matrix.fromArray(s.transform.matrix),a.matrix.decompose(a.position,a.quaternion,a.scale),a.matrixWorldNeedsUpdate=!0,s.linearVelocity?(a.hasLinearVelocity=!0,a.linearVelocity.copy(s.linearVelocity)):a.hasLinearVelocity=!1,s.angularVelocity?(a.hasAngularVelocity=!0,a.angularVelocity.copy(s.angularVelocity)):a.hasAngularVelocity=!1,this.dispatchEvent(A0)))}return a!==null&&(a.visible=s!==null),l!==null&&(l.visible=r!==null),c!==null&&(c.visible=o!==null),this}_getHandJoint(e,t){if(e.joints[t.jointName]===void 0){let i=new Ze;i.matrixAutoUpdate=!1,i.visible=!1,e.joints[t.jointName]=i,e.add(i)}return e.joints[t.jointName]}},Wf={aliceblue:15792383,antiquewhite:16444375,aqua:65535,aquamarine:8388564,azure:15794175,beige:16119260,bisque:16770244,black:0,blanchedalmond:16772045,blue:255,blueviolet:9055202,brown:10824234,burlywood:14596231,cadetblue:6266528,chartreuse:8388352,chocolate:13789470,coral:16744272,cornflowerblue:6591981,cornsilk:16775388,crimson:14423100,cyan:65535,darkblue:139,darkcyan:35723,darkgoldenrod:12092939,darkgray:11119017,darkgreen:25600,darkgrey:11119017,darkkhaki:12433259,darkmagenta:9109643,darkolivegreen:5597999,darkorange:16747520,darkorchid:10040012,darkred:9109504,darksalmon:15308410,darkseagreen:9419919,darkslateblue:4734347,darkslategray:3100495,darkslategrey:3100495,darkturquoise:52945,darkviolet:9699539,deeppink:16716947,deepskyblue:49151,dimgray:6908265,dimgrey:6908265,dodgerblue:2003199,firebrick:11674146,floralwhite:16775920,forestgreen:2263842,fuchsia:16711935,gainsboro:14474460,ghostwhite:16316671,gold:16766720,goldenrod:14329120,gray:8421504,green:32768,greenyellow:11403055,grey:8421504,honeydew:15794160,hotpink:16738740,indianred:13458524,indigo:4915330,ivory:16777200,khaki:15787660,lavender:15132410,lavenderblush:16773365,lawngreen:8190976,lemonchiffon:16775885,lightblue:11393254,lightcoral:15761536,lightcyan:14745599,lightgoldenrodyellow:16448210,lightgray:13882323,lightgreen:9498256,lightgrey:13882323,lightpink:16758465,lightsalmon:16752762,lightseagreen:2142890,lightskyblue:8900346,lightslategray:7833753,lightslategrey:7833753,lightsteelblue:11584734,lightyellow:16777184,lime:65280,limegreen:3329330,linen:16445670,magenta:16711935,maroon:8388608,mediumaquamarine:6737322,mediumblue:205,mediumorchid:12211667,mediumpurple:9662683,mediumseagreen:3978097,mediumslateblue:8087790,mediumspringgreen:64154,mediumturquoise:4772300,mediumvioletred:13047173,midnightblue:1644912,mintcream:16121850,mistyrose:16770273,moccasin:16770229,navajowhite:16768685,navy:128,oldlace:16643558,olive:8421376,olivedrab:7048739,orange:16753920,orangered:16729344,orchid:14315734,palegoldenrod:15657130,palegreen:10025880,paleturquoise:11529966,palevioletred:14381203,papayawhip:16773077,peachpuff:16767673,peru:13468991,pink:16761035,plum:14524637,powderblue:11591910,purple:8388736,rebeccapurple:6697881,red:16711680,rosybrown:12357519,royalblue:4286945,saddlebrown:9127187,salmon:16416882,sandybrown:16032864,seagreen:3050327,seashell:16774638,sienna:10506797,silver:12632256,skyblue:8900331,slateblue:6970061,slategray:7372944,slategrey:7372944,snow:16775930,springgreen:65407,steelblue:4620980,tan:13808780,teal:32896,thistle:14204888,tomato:16737095,turquoise:4251856,violet:15631086,wheat:16113331,white:16777215,whitesmoke:16119285,yellow:16776960,yellowgreen:10145074},os={h:0,s:0,l:0},va={h:0,s:0,l:0};function sh(n,e,t){return t<0&&(t+=1),t>1&&(t-=1),t<1/6?n+(e-n)*6*t:t<1/2?e:t<2/3?n+(e-n)*6*(2/3-t):n}var Ne=class{constructor(e,t,i){return this.isColor=!0,this.r=1,this.g=1,this.b=1,this.set(e,t,i)}set(e,t,i){if(t===void 0&&i===void 0){let s=e;s&&s.isColor?this.copy(s):typeof s=="number"?this.setHex(s):typeof s=="string"&&this.setStyle(s)}else this.setRGB(e,t,i);return this}setScalar(e){return this.r=e,this.g=e,this.b=e,this}setHex(e,t=Vt){return e=Math.floor(e),this.r=(e>>16&255)/255,this.g=(e>>8&255)/255,this.b=(e&255)/255,ht.colorSpaceToWorking(this,t),this}setRGB(e,t,i,s=ht.workingColorSpace){return this.r=e,this.g=t,this.b=i,ht.colorSpaceToWorking(this,s),this}setHSL(e,t,i,s=ht.workingColorSpace){if(e=m0(e,1),t=lt(t,0,1),i=lt(i,0,1),t===0)this.r=this.g=this.b=i;else{let r=i<=.5?i*(1+t):i+t-i*t,o=2*i-r;this.r=sh(o,r,e+1/3),this.g=sh(o,r,e),this.b=sh(o,r,e-1/3)}return ht.colorSpaceToWorking(this,s),this}setStyle(e,t=Vt){function i(r){r!==void 0&&parseFloat(r)<1&&qe("Color: Alpha component of "+e+" will be ignored.")}let s;if(s=/^(\w+)\(([^\)]*)\)/.exec(e)){let r,o=s[1],a=s[2];switch(o){case"rgb":case"rgba":if(r=/^\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(a))return i(r[4]),this.setRGB(Math.min(255,parseInt(r[1],10))/255,Math.min(255,parseInt(r[2],10))/255,Math.min(255,parseInt(r[3],10))/255,t);if(r=/^\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(a))return i(r[4]),this.setRGB(Math.min(100,parseFloat(r[1]))/100,Math.min(100,parseFloat(r[2]))/100,Math.min(100,parseFloat(r[3]))/100,t);break;case"hsl":case"hsla":if(r=/^\s*([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(a))return i(r[4]),this.setHSL(parseFloat(r[1])/360,parseFloat(r[2])/100,parseFloat(r[3])/100,t);break;default:qe("Color: Unknown color model "+e)}}else if(s=/^\#([A-Fa-f\d]+)$/.exec(e)){let r=s[1],o=r.length;if(o===3)return this.setRGB(parseInt(r.charAt(0),16)/15,parseInt(r.charAt(1),16)/15,parseInt(r.charAt(2),16)/15,t);if(o===6)return this.setHex(parseInt(r,16),t);qe("Color: Invalid hex color "+e)}else if(e&&e.length>0)return this.setColorName(e,t);return this}setColorName(e,t=Vt){let i=Wf[e.toLowerCase()];return i!==void 0?this.setHex(i,t):qe("Color: Unknown color "+e),this}clone(){return new this.constructor(this.r,this.g,this.b)}copy(e){return this.r=e.r,this.g=e.g,this.b=e.b,this}copySRGBToLinear(e){return this.r=Hi(e.r),this.g=Hi(e.g),this.b=Hi(e.b),this}copyLinearToSRGB(e){return this.r=yr(e.r),this.g=yr(e.g),this.b=yr(e.b),this}convertSRGBToLinear(){return this.copySRGBToLinear(this),this}convertLinearToSRGB(){return this.copyLinearToSRGB(this),this}getHex(e=Vt){return ht.workingToColorSpace(bn.copy(this),e),Math.round(lt(bn.r*255,0,255))*65536+Math.round(lt(bn.g*255,0,255))*256+Math.round(lt(bn.b*255,0,255))}getHexString(e=Vt){return("000000"+this.getHex(e).toString(16)).slice(-6)}getHSL(e,t=ht.workingColorSpace){ht.workingToColorSpace(bn.copy(this),t);let i=bn.r,s=bn.g,r=bn.b,o=Math.max(i,s,r),a=Math.min(i,s,r),l,c,h=(a+o)/2;if(a===o)l=0,c=0;else{let d=o-a;switch(c=h<=.5?d/(o+a):d/(2-o-a),o){case i:l=(s-r)/d+(s<r?6:0);break;case s:l=(r-i)/d+2;break;case r:l=(i-s)/d+4;break}l/=6}return e.h=l,e.s=c,e.l=h,e}getRGB(e,t=ht.workingColorSpace){return ht.workingToColorSpace(bn.copy(this),t),e.r=bn.r,e.g=bn.g,e.b=bn.b,e}getStyle(e=Vt){ht.workingToColorSpace(bn.copy(this),e);let t=bn.r,i=bn.g,s=bn.b;return e!==Vt?`color(${e} ${t.toFixed(3)} ${i.toFixed(3)} ${s.toFixed(3)})`:`rgb(${Math.round(t*255)},${Math.round(i*255)},${Math.round(s*255)})`}offsetHSL(e,t,i){return this.getHSL(os),this.setHSL(os.h+e,os.s+t,os.l+i)}add(e){return this.r+=e.r,this.g+=e.g,this.b+=e.b,this}addColors(e,t){return this.r=e.r+t.r,this.g=e.g+t.g,this.b=e.b+t.b,this}addScalar(e){return this.r+=e,this.g+=e,this.b+=e,this}sub(e){return this.r=Math.max(0,this.r-e.r),this.g=Math.max(0,this.g-e.g),this.b=Math.max(0,this.b-e.b),this}multiply(e){return this.r*=e.r,this.g*=e.g,this.b*=e.b,this}multiplyScalar(e){return this.r*=e,this.g*=e,this.b*=e,this}lerp(e,t){return this.r+=(e.r-this.r)*t,this.g+=(e.g-this.g)*t,this.b+=(e.b-this.b)*t,this}lerpColors(e,t,i){return this.r=e.r+(t.r-e.r)*i,this.g=e.g+(t.g-e.g)*i,this.b=e.b+(t.b-e.b)*i,this}lerpHSL(e,t){this.getHSL(os),e.getHSL(va);let i=Kc(os.h,va.h,t),s=Kc(os.s,va.s,t),r=Kc(os.l,va.l,t);return this.setHSL(i,s,r),this}setFromVector3(e){return this.r=e.x,this.g=e.y,this.b=e.z,this}applyMatrix3(e){let t=this.r,i=this.g,s=this.b,r=e.elements;return this.r=r[0]*t+r[3]*i+r[6]*s,this.g=r[1]*t+r[4]*i+r[7]*s,this.b=r[2]*t+r[5]*i+r[8]*s,this}equals(e){return e.r===this.r&&e.g===this.g&&e.b===this.b}fromArray(e,t=0){return this.r=e[t],this.g=e[t+1],this.b=e[t+2],this}toArray(e=[],t=0){return e[t]=this.r,e[t+1]=this.g,e[t+2]=this.b,e}fromBufferAttribute(e,t){return this.r=e.getX(t),this.g=e.getY(t),this.b=e.getZ(t),this}toJSON(){return this.getHex()}*[Symbol.iterator](){yield this.r,yield this.g,yield this.b}},bn=new Ne;Ne.NAMES=Wf;var vo=class n{constructor(e,t=1,i=1e3){this.isFog=!0,this.name="",this.color=new Ne(e),this.near=t,this.far=i}clone(){return new n(this.color,this.near,this.far)}toJSON(){return{type:"Fog",name:this.name,color:this.color.getHex(),near:this.near,far:this.far}}},un=class extends Kt{constructor(){super(),this.isScene=!0,this.type="Scene",this.background=null,this.environment=null,this.fog=null,this.backgroundBlurriness=0,this.backgroundIntensity=1,this.backgroundRotation=new Gt,this.environmentIntensity=1,this.environmentRotation=new Gt,this.overrideMaterial=null,typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("observe",{detail:this}))}copy(e,t){return super.copy(e,t),this.background=e.background!==null?e.background.clone():null,this.environment=e.environment!==null?e.environment.clone():null,this.fog=e.fog!==null?e.fog.clone():null,this.backgroundBlurriness=e.backgroundBlurriness,this.backgroundIntensity=e.backgroundIntensity,this.backgroundRotation.copy(e.backgroundRotation),this.environmentIntensity=e.environmentIntensity,this.environmentRotation.copy(e.environmentRotation),this.overrideMaterial=e.overrideMaterial!==null?e.overrideMaterial.clone():null,this.matrixAutoUpdate=e.matrixAutoUpdate,this}toJSON(e){let t=super.toJSON(e);return this.fog!==null&&(t.object.fog=this.fog.toJSON()),t.object.backgroundBlurriness=this.backgroundBlurriness,t.object.backgroundIntensity=this.backgroundIntensity,t.object.backgroundRotation=this.backgroundRotation.toArray(),t.object.environmentIntensity=this.environmentIntensity,t.object.environmentRotation=this.environmentRotation.toArray(),t}},mi=new M,Oi=new M,rh=new M,Bi=new M,hr=new M,ur=new M,Dd=new M,oh=new M,ah=new M,lh=new M,ch=new ct,hh=new ct,uh=new ct,hs=class n{constructor(e=new M,t=new M,i=new M){this.a=e,this.b=t,this.c=i}static getNormal(e,t,i,s){s.subVectors(i,t),mi.subVectors(e,t),s.cross(mi);let r=s.lengthSq();return r>0?s.multiplyScalar(1/Math.sqrt(r)):s.set(0,0,0)}static getBarycoord(e,t,i,s,r){mi.subVectors(s,t),Oi.subVectors(i,t),rh.subVectors(e,t);let o=mi.dot(mi),a=mi.dot(Oi),l=mi.dot(rh),c=Oi.dot(Oi),h=Oi.dot(rh),d=o*c-a*a;if(d===0)return r.set(0,0,0),null;let u=1/d,f=(c*l-a*h)*u,p=(o*h-a*l)*u;return r.set(1-f-p,p,f)}static containsPoint(e,t,i,s){return this.getBarycoord(e,t,i,s,Bi)===null?!1:Bi.x>=0&&Bi.y>=0&&Bi.x+Bi.y<=1}static getInterpolation(e,t,i,s,r,o,a,l){return this.getBarycoord(e,t,i,s,Bi)===null?(l.x=0,l.y=0,"z"in l&&(l.z=0),"w"in l&&(l.w=0),null):(l.setScalar(0),l.addScaledVector(r,Bi.x),l.addScaledVector(o,Bi.y),l.addScaledVector(a,Bi.z),l)}static getInterpolatedAttribute(e,t,i,s,r,o){return ch.setScalar(0),hh.setScalar(0),uh.setScalar(0),ch.fromBufferAttribute(e,t),hh.fromBufferAttribute(e,i),uh.fromBufferAttribute(e,s),o.setScalar(0),o.addScaledVector(ch,r.x),o.addScaledVector(hh,r.y),o.addScaledVector(uh,r.z),o}static isFrontFacing(e,t,i,s){return mi.subVectors(i,t),Oi.subVectors(e,t),mi.cross(Oi).dot(s)<0}set(e,t,i){return this.a.copy(e),this.b.copy(t),this.c.copy(i),this}setFromPointsAndIndices(e,t,i,s){return this.a.copy(e[t]),this.b.copy(e[i]),this.c.copy(e[s]),this}setFromAttributeAndIndices(e,t,i,s){return this.a.fromBufferAttribute(e,t),this.b.fromBufferAttribute(e,i),this.c.fromBufferAttribute(e,s),this}clone(){return new this.constructor().copy(this)}copy(e){return this.a.copy(e.a),this.b.copy(e.b),this.c.copy(e.c),this}getArea(){return mi.subVectors(this.c,this.b),Oi.subVectors(this.a,this.b),mi.cross(Oi).length()*.5}getMidpoint(e){return e.addVectors(this.a,this.b).add(this.c).multiplyScalar(1/3)}getNormal(e){return n.getNormal(this.a,this.b,this.c,e)}getPlane(e){return e.setFromCoplanarPoints(this.a,this.b,this.c)}getBarycoord(e,t){return n.getBarycoord(e,this.a,this.b,this.c,t)}getInterpolation(e,t,i,s,r){return n.getInterpolation(e,this.a,this.b,this.c,t,i,s,r)}containsPoint(e){return n.containsPoint(e,this.a,this.b,this.c)}isFrontFacing(e){return n.isFrontFacing(this.a,this.b,this.c,e)}intersectsBox(e){return e.intersectsTriangle(this)}closestPointToPoint(e,t){let i=this.a,s=this.b,r=this.c,o,a;hr.subVectors(s,i),ur.subVectors(r,i),oh.subVectors(e,i);let l=hr.dot(oh),c=ur.dot(oh);if(l<=0&&c<=0)return t.copy(i);ah.subVectors(e,s);let h=hr.dot(ah),d=ur.dot(ah);if(h>=0&&d<=h)return t.copy(s);let u=l*d-h*c;if(u<=0&&l>=0&&h<=0&&l-h>0)return o=l/(l-h),t.copy(i).addScaledVector(hr,o);lh.subVectors(e,r);let f=hr.dot(lh),p=ur.dot(lh);if(p>=0&&f<=p)return t.copy(r);let v=f*c-l*p;if(v<=0&&c>=0&&p<=0)return a=c/(c-p),t.copy(i).addScaledVector(ur,a);let g=h*p-f*d;if(g<=0&&d-h>=0&&f-p>=0)return Dd.subVectors(r,s),a=(d-h)/(d-h+(f-p)),t.copy(s).addScaledVector(Dd,a);let m=1/(g+v+u);return o=v*m,a=u*m,t.copy(i).addScaledVector(hr,o).addScaledVector(ur,a)}equals(e){return e.a.equals(this.a)&&e.b.equals(this.b)&&e.c.equals(this.c)}},qn=class{constructor(e=new M(1/0,1/0,1/0),t=new M(-1/0,-1/0,-1/0)){this.isBox3=!0,this.min=e,this.max=t}set(e,t){return this.min.copy(e),this.max.copy(t),this}setFromArray(e){this.makeEmpty();for(let t=0,i=e.length;t<i;t+=3)this.expandByPoint(gi.fromArray(e,t));return this}setFromBufferAttribute(e){this.makeEmpty();for(let t=0,i=e.count;t<i;t++)this.expandByPoint(gi.fromBufferAttribute(e,t));return this}setFromPoints(e){this.makeEmpty();for(let t=0,i=e.length;t<i;t++)this.expandByPoint(e[t]);return this}setFromCenterAndSize(e,t){let i=gi.copy(t).multiplyScalar(.5);return this.min.copy(e).sub(i),this.max.copy(e).add(i),this}setFromObject(e,t=!1){return this.makeEmpty(),this.expandByObject(e,t)}clone(){return new this.constructor().copy(this)}copy(e){return this.min.copy(e.min),this.max.copy(e.max),this}makeEmpty(){return this.min.x=this.min.y=this.min.z=1/0,this.max.x=this.max.y=this.max.z=-1/0,this}isEmpty(){return this.max.x<this.min.x||this.max.y<this.min.y||this.max.z<this.min.z}getCenter(e){return this.isEmpty()?e.set(0,0,0):e.addVectors(this.min,this.max).multiplyScalar(.5)}getSize(e){return this.isEmpty()?e.set(0,0,0):e.subVectors(this.max,this.min)}expandByPoint(e){return this.min.min(e),this.max.max(e),this}expandByVector(e){return this.min.sub(e),this.max.add(e),this}expandByScalar(e){return this.min.addScalar(-e),this.max.addScalar(e),this}expandByObject(e,t=!1){e.updateWorldMatrix(!1,!1);let i=e.geometry;if(i!==void 0){let r=i.getAttribute("position");if(t===!0&&r!==void 0&&e.isInstancedMesh!==!0&&e.isBatchedMesh!==!0)for(let o=0,a=r.count;o<a;o++)e.isMesh===!0?e.getVertexPosition(o,gi):gi.fromBufferAttribute(r,o),gi.applyMatrix4(e.matrixWorld),this.expandByPoint(gi);else e.boundingBox!==void 0?(e.boundingBox===null&&e.computeBoundingBox(),_a.copy(e.boundingBox)):(i.boundingBox===null&&i.computeBoundingBox(),_a.copy(i.boundingBox)),_a.applyMatrix4(e.matrixWorld),this.union(_a)}let s=e.children;for(let r=0,o=s.length;r<o;r++)this.expandByObject(s[r],t);return this}containsPoint(e){return e.x>=this.min.x&&e.x<=this.max.x&&e.y>=this.min.y&&e.y<=this.max.y&&e.z>=this.min.z&&e.z<=this.max.z}containsBox(e){return this.min.x<=e.min.x&&e.max.x<=this.max.x&&this.min.y<=e.min.y&&e.max.y<=this.max.y&&this.min.z<=e.min.z&&e.max.z<=this.max.z}getParameter(e,t){return t.set((e.x-this.min.x)/(this.max.x-this.min.x),(e.y-this.min.y)/(this.max.y-this.min.y),(e.z-this.min.z)/(this.max.z-this.min.z))}intersectsBox(e){return e.max.x>=this.min.x&&e.min.x<=this.max.x&&e.max.y>=this.min.y&&e.min.y<=this.max.y&&e.max.z>=this.min.z&&e.min.z<=this.max.z}intersectsSphere(e){return this.clampPoint(e.center,gi),gi.distanceToSquared(e.center)<=e.radius*e.radius}intersectsPlane(e){let t,i;return e.normal.x>0?(t=e.normal.x*this.min.x,i=e.normal.x*this.max.x):(t=e.normal.x*this.max.x,i=e.normal.x*this.min.x),e.normal.y>0?(t+=e.normal.y*this.min.y,i+=e.normal.y*this.max.y):(t+=e.normal.y*this.max.y,i+=e.normal.y*this.min.y),e.normal.z>0?(t+=e.normal.z*this.min.z,i+=e.normal.z*this.max.z):(t+=e.normal.z*this.max.z,i+=e.normal.z*this.min.z),t<=-e.constant&&i>=-e.constant}intersectsTriangle(e){if(this.isEmpty())return!1;this.getCenter(io),ya.subVectors(this.max,io),dr.subVectors(e.a,io),fr.subVectors(e.b,io),pr.subVectors(e.c,io),as.subVectors(fr,dr),ls.subVectors(pr,fr),Os.subVectors(dr,pr);let t=[0,-as.z,as.y,0,-ls.z,ls.y,0,-Os.z,Os.y,as.z,0,-as.x,ls.z,0,-ls.x,Os.z,0,-Os.x,-as.y,as.x,0,-ls.y,ls.x,0,-Os.y,Os.x,0];return!dh(t,dr,fr,pr,ya)||(t=[1,0,0,0,1,0,0,0,1],!dh(t,dr,fr,pr,ya))?!1:(Ma.crossVectors(as,ls),t=[Ma.x,Ma.y,Ma.z],dh(t,dr,fr,pr,ya))}clampPoint(e,t){return t.copy(e).clamp(this.min,this.max)}distanceToPoint(e){return this.clampPoint(e,gi).distanceTo(e)}getBoundingSphere(e){return this.isEmpty()?e.makeEmpty():(this.getCenter(e.center),e.radius=this.getSize(gi).length()*.5),e}intersect(e){return this.min.max(e.min),this.max.min(e.max),this.isEmpty()&&this.makeEmpty(),this}union(e){return this.min.min(e.min),this.max.max(e.max),this}applyMatrix4(e){return this.isEmpty()?this:(ki[0].set(this.min.x,this.min.y,this.min.z).applyMatrix4(e),ki[1].set(this.min.x,this.min.y,this.max.z).applyMatrix4(e),ki[2].set(this.min.x,this.max.y,this.min.z).applyMatrix4(e),ki[3].set(this.min.x,this.max.y,this.max.z).applyMatrix4(e),ki[4].set(this.max.x,this.min.y,this.min.z).applyMatrix4(e),ki[5].set(this.max.x,this.min.y,this.max.z).applyMatrix4(e),ki[6].set(this.max.x,this.max.y,this.min.z).applyMatrix4(e),ki[7].set(this.max.x,this.max.y,this.max.z).applyMatrix4(e),this.setFromPoints(ki),this)}translate(e){return this.min.add(e),this.max.add(e),this}equals(e){return e.min.equals(this.min)&&e.max.equals(this.max)}toJSON(){return{min:this.min.toArray(),max:this.max.toArray()}}fromJSON(e){return this.min.fromArray(e.min),this.max.fromArray(e.max),this}},ki=[new M,new M,new M,new M,new M,new M,new M,new M],gi=new M,_a=new qn,dr=new M,fr=new M,pr=new M,as=new M,ls=new M,Os=new M,io=new M,ya=new M,Ma=new M,Bs=new M;function dh(n,e,t,i,s){for(let r=0,o=n.length-3;r<=o;r+=3){Bs.fromArray(n,r);let a=s.x*Math.abs(Bs.x)+s.y*Math.abs(Bs.y)+s.z*Math.abs(Bs.z),l=e.dot(Bs),c=t.dot(Bs),h=i.dot(Bs);if(Math.max(-Math.max(l,c,h),Math.min(l,c,h))>a)return!1}return!0}var Zt=new M,ba=new ce,R0=0,Sn=class extends wi{constructor(e,t,i=!1){if(super(),Array.isArray(e))throw new TypeError("THREE.BufferAttribute: array should be a Typed Array.");this.isBufferAttribute=!0,Object.defineProperty(this,"id",{value:R0++}),this.name="",this.array=e,this.itemSize=t,this.count=e!==void 0?e.length/t:0,this.normalized=i,this.usage=Bf,this.updateRanges=[],this.gpuType=Hn,this.version=0,this._normalizationScale=e!==void 0?Qh(e):void 0}onUploadCallback(){}set needsUpdate(e){e===!0&&this.version++}setUsage(e){return this.usage=e,this}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}copy(e){return this.name=e.name,this.array=new e.array.constructor(e.array),this.itemSize=e.itemSize,this.count=e.count,this.normalized=e.normalized,this.usage=e.usage,this.gpuType=e.gpuType,this._normalizationScale=e._normalizationScale,this}copyAt(e,t,i){e*=this.itemSize,i*=t.itemSize;for(let s=0,r=this.itemSize;s<r;s++)this.array[e+s]=t.array[i+s];return this}copyArray(e){return this.array.set(e),this}applyMatrix3(e){if(this.itemSize===2)for(let t=0,i=this.count;t<i;t++)ba.fromBufferAttribute(this,t),ba.applyMatrix3(e),this.setXY(t,ba.x,ba.y);else if(this.itemSize===3)for(let t=0,i=this.count;t<i;t++)Zt.fromBufferAttribute(this,t),Zt.applyMatrix3(e),this.setXYZ(t,Zt.x,Zt.y,Zt.z);return this}applyMatrix4(e){for(let t=0,i=this.count;t<i;t++)Zt.fromBufferAttribute(this,t),Zt.applyMatrix4(e),this.setXYZ(t,Zt.x,Zt.y,Zt.z);return this}applyNormalMatrix(e){for(let t=0,i=this.count;t<i;t++)Zt.fromBufferAttribute(this,t),Zt.applyNormalMatrix(e),this.setXYZ(t,Zt.x,Zt.y,Zt.z);return this}transformDirection(e){for(let t=0,i=this.count;t<i;t++)Zt.fromBufferAttribute(this,t),Zt.transformDirection(e),this.setXYZ(t,Zt.x,Zt.y,Zt.z);return this}set(e,t=0){return this.array.set(e,t),this}getComponent(e,t){let i=this.array[e*this.itemSize+t];return this.normalized&&(i=this._denormalize(i)),i}setComponent(e,t,i){return this.normalized&&(i=this._normalize(i)),this.array[e*this.itemSize+t]=i,this}getX(e){let t=this.array[e*this.itemSize];return this.normalized&&(t=this._denormalize(t)),t}setX(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize]=t,this}getY(e){let t=this.array[e*this.itemSize+1];return this.normalized&&(t=this._denormalize(t)),t}setY(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+1]=t,this}getZ(e){let t=this.array[e*this.itemSize+2];return this.normalized&&(t=this._denormalize(t)),t}setZ(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+2]=t,this}getW(e){let t=this.array[e*this.itemSize+3];return this.normalized&&(t=this._denormalize(t)),t}setW(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+3]=t,this}setXY(e,t,i){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),i=this._normalize(i)),this.array[e+0]=t,this.array[e+1]=i,this}setXYZ(e,t,i,s){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),i=this._normalize(i),s=this._normalize(s)),this.array[e+0]=t,this.array[e+1]=i,this.array[e+2]=s,this}setXYZW(e,t,i,s,r){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),i=this._normalize(i),s=this._normalize(s),r=this._normalize(r)),this.array[e+0]=t,this.array[e+1]=i,this.array[e+2]=s,this.array[e+3]=r,this}onUpload(e){return this.onUploadCallback=e,this}clone(){return new this.constructor(this.array,this.itemSize).copy(this)}toJSON(){let e={itemSize:this.itemSize,type:this.array.constructor.name,array:Array.from(this.array),normalized:this.normalized};return e.name=this.name,e.usage=this.usage,e.gpuType=this.gpuType,e}dispose(){this.dispatchEvent({type:"dispose"})}_denormalize(e){let t=this._normalizationScale;return t!==void 0?Math.max(e/t,-1):g0(e,this.array)}_normalize(e){let t=this._normalizationScale;return t!==void 0?Math.round(e*t):x0(e,this.array)}};var _o=class extends Sn{constructor(e,t,i){super(new Uint16Array(e),t,i)}};var yo=class extends Sn{constructor(e,t,i){super(new Uint32Array(e),t,i)}};var ze=class extends Sn{constructor(e,t,i){super(new Float32Array(e),t,i)}},C0=new qn,so=new M,fh=new M,Ti=class{constructor(e=new M,t=-1){this.isSphere=!0,this.center=e,this.radius=t}set(e,t){return this.center.copy(e),this.radius=t,this}setFromPoints(e,t){let i=this.center;t!==void 0?i.copy(t):C0.setFromPoints(e).getCenter(i);let s=0;for(let r=0,o=e.length;r<o;r++)s=Math.max(s,i.distanceToSquared(e[r]));return this.radius=Math.sqrt(s),this}copy(e){return this.center.copy(e.center),this.radius=e.radius,this}isEmpty(){return this.radius<0}makeEmpty(){return this.center.set(0,0,0),this.radius=-1,this}containsPoint(e){return e.distanceToSquared(this.center)<=this.radius*this.radius}distanceToPoint(e){return e.distanceTo(this.center)-this.radius}intersectsSphere(e){let t=this.radius+e.radius;return e.center.distanceToSquared(this.center)<=t*t}intersectsBox(e){return e.intersectsSphere(this)}intersectsPlane(e){return Math.abs(e.distanceToPoint(this.center))<=this.radius}clampPoint(e,t){let i=this.center.distanceToSquared(e);return t.copy(e),i>this.radius*this.radius&&(t.sub(this.center).normalize(),t.multiplyScalar(this.radius).add(this.center)),t}getBoundingBox(e){return this.isEmpty()?(e.makeEmpty(),e):(e.set(this.center,this.center),e.expandByScalar(this.radius),e)}applyMatrix4(e){return this.center.applyMatrix4(e),this.radius=this.radius*e.getMaxScaleOnAxis(),this}translate(e){return this.center.add(e),this}expandByPoint(e){if(this.isEmpty())return this.center.copy(e),this.radius=0,this;so.subVectors(e,this.center);let t=so.lengthSq();if(t>this.radius*this.radius){let i=Math.sqrt(t),s=(i-this.radius)*.5;this.center.addScaledVector(so,s/i),this.radius+=s}return this}union(e){return e.isEmpty()?this:this.isEmpty()?(this.copy(e),this):(this.center.equals(e.center)===!0?this.radius=Math.max(this.radius,e.radius):(fh.subVectors(e.center,this.center).setLength(e.radius),this.expandByPoint(so.copy(e.center).add(fh)),this.expandByPoint(so.copy(e.center).sub(fh))),this)}equals(e){return e.center.equals(this.center)&&e.radius===this.radius}clone(){return new this.constructor().copy(this)}toJSON(){return{radius:this.radius,center:this.center.toArray()}}fromJSON(e){return this.radius=e.radius,this.center.fromArray(e.center),this}},P0=0,oi=new Ce,ph=new Kt,mr=new M,Xn=new qn,ro=new qn,hn=new M,ut=class n extends wi{constructor(){super(),this.isBufferGeometry=!0,Object.defineProperty(this,"id",{value:P0++}),this.uuid=Yo(),this.name="",this.type="BufferGeometry",this.index=null,this.indirect=null,this.indirectOffset=0,this.attributes={},this.morphAttributes={},this.morphTargetsRelative=!1,this.groups=[],this.boundingBox=null,this.boundingSphere=null,this.drawRange={start:0,count:1/0},this.userData={},this._transformed=!1}getIndex(){return this.index}setIndex(e){return Array.isArray(e)?this.index=new(f0(e)?yo:_o)(e,1):this.index=e,this}setIndirect(e,t=0){return this.indirect=e,this.indirectOffset=t,this}getIndirect(){return this.indirect}getAttribute(e){return this.attributes[e]}setAttribute(e,t){return this.attributes[e]=t,this}deleteAttribute(e){return delete this.attributes[e],this}hasAttribute(e){return this.attributes[e]!==void 0}addGroup(e,t,i=0){this.groups.push({start:e,count:t,materialIndex:i})}clearGroups(){this.groups=[]}setDrawRange(e,t){this.drawRange.start=e,this.drawRange.count=t}applyMatrix4(e){let t=this.attributes.position;t!==void 0&&(t.applyMatrix4(e),t.needsUpdate=!0);let i=this.attributes.normal;if(i!==void 0){let r=new Ye().getNormalMatrix(e);i.applyNormalMatrix(r),i.needsUpdate=!0}let s=this.attributes.tangent;return s!==void 0&&(s.transformDirection(e),s.needsUpdate=!0),this.boundingBox!==null&&this.computeBoundingBox(),this.boundingSphere!==null&&this.computeBoundingSphere(),this._transformed=!0,this}applyQuaternion(e){return oi.makeRotationFromQuaternion(e),this.applyMatrix4(oi),this}rotateX(e){return oi.makeRotationX(e),this.applyMatrix4(oi),this}rotateY(e){return oi.makeRotationY(e),this.applyMatrix4(oi),this}rotateZ(e){return oi.makeRotationZ(e),this.applyMatrix4(oi),this}translate(e,t,i){return oi.makeTranslation(e,t,i),this.applyMatrix4(oi),this}scale(e,t,i){return oi.makeScale(e,t,i),this.applyMatrix4(oi),this}lookAt(e){return ph.lookAt(e),ph.updateMatrix(),this.applyMatrix4(ph.matrix),this}center(){return this.computeBoundingBox(),this.boundingBox.getCenter(mr).negate(),this.translate(mr.x,mr.y,mr.z),this}setFromPoints(e){let t=this.getAttribute("position");if(t===void 0){let i=[];for(let s=0,r=e.length;s<r;s++){let o=e[s];i.push(o.x,o.y,o.z||0)}this.setAttribute("position",new ze(i,3))}else{let i=Math.min(e.length,t.count);for(let s=0;s<i;s++){let r=e[s];t.setXYZ(s,r.x,r.y,r.z||0)}e.length>t.count&&qe("BufferGeometry: Buffer size too small for points data. Use .dispose() and create a new geometry."),t.needsUpdate=!0}return this}computeBoundingBox(){this.boundingBox===null&&(this.boundingBox=new qn);let e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute){je("BufferGeometry.computeBoundingBox(): GLBufferAttribute requires a manual bounding box.",this),this.boundingBox.set(new M(-1/0,-1/0,-1/0),new M(1/0,1/0,1/0));return}if(e!==void 0){if(this.boundingBox.setFromBufferAttribute(e),t)for(let i=0,s=t.length;i<s;i++){let r=t[i];Xn.setFromBufferAttribute(r),this.morphTargetsRelative?(hn.addVectors(this.boundingBox.min,Xn.min),this.boundingBox.expandByPoint(hn),hn.addVectors(this.boundingBox.max,Xn.max),this.boundingBox.expandByPoint(hn)):(this.boundingBox.expandByPoint(Xn.min),this.boundingBox.expandByPoint(Xn.max))}}else this.boundingBox.makeEmpty();(isNaN(this.boundingBox.min.x)||isNaN(this.boundingBox.min.y)||isNaN(this.boundingBox.min.z))&&je('BufferGeometry.computeBoundingBox(): Computed min/max have NaN values. The "position" attribute is likely to have NaN values.',this)}computeBoundingSphere(){this.boundingSphere===null&&(this.boundingSphere=new Ti);let e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute){je("BufferGeometry.computeBoundingSphere(): GLBufferAttribute requires a manual bounding sphere.",this),this.boundingSphere.set(new M,1/0);return}if(e){let i=this.boundingSphere.center;if(Xn.setFromBufferAttribute(e),t)for(let r=0,o=t.length;r<o;r++){let a=t[r];ro.setFromBufferAttribute(a),this.morphTargetsRelative?(hn.addVectors(Xn.min,ro.min),Xn.expandByPoint(hn),hn.addVectors(Xn.max,ro.max),Xn.expandByPoint(hn)):(Xn.expandByPoint(ro.min),Xn.expandByPoint(ro.max))}Xn.getCenter(i);let s=0;for(let r=0,o=e.count;r<o;r++)hn.fromBufferAttribute(e,r),s=Math.max(s,i.distanceToSquared(hn));if(t)for(let r=0,o=t.length;r<o;r++){let a=t[r],l=this.morphTargetsRelative;for(let c=0,h=a.count;c<h;c++)hn.fromBufferAttribute(a,c),l&&(mr.fromBufferAttribute(e,c),hn.add(mr)),s=Math.max(s,i.distanceToSquared(hn))}this.boundingSphere.radius=Math.sqrt(s),isNaN(this.boundingSphere.radius)&&je('BufferGeometry.computeBoundingSphere(): Computed radius is NaN. The "position" attribute is likely to have NaN values.',this)}}computeTangents(){let e=this.index,t=this.attributes;if(e===null||t.position===void 0||t.normal===void 0||t.uv===void 0){je("BufferGeometry: .computeTangents() failed. Missing required attributes (index, position, normal or uv)");return}let i=t.position,s=t.normal,r=t.uv,o=this.getAttribute("tangent");(o===void 0||o.count!==i.count)&&(o=new Sn(new Float32Array(4*i.count),4),this.setAttribute("tangent",o));let a=[],l=[],c=new Uint8Array(i.count);for(let L=0;L<i.count;L++)a[L]=new M,l[L]=new M;let h=new M,d=new M,u=new M,f=new ce,p=new ce,v=new ce,g=new M,m=new M;function _(L,P,U){c[L]=c[P]=c[U]=1,h.fromBufferAttribute(i,L),d.fromBufferAttribute(i,P),u.fromBufferAttribute(i,U),f.fromBufferAttribute(r,L),p.fromBufferAttribute(r,P),v.fromBufferAttribute(r,U),d.sub(h),u.sub(h),p.sub(f),v.sub(f);let k=1/(p.x*v.y-v.x*p.y);isFinite(k)&&(g.copy(d).multiplyScalar(v.y).addScaledVector(u,-p.y).multiplyScalar(k),m.copy(u).multiplyScalar(p.x).addScaledVector(d,-v.x).multiplyScalar(k),a[L].add(g),a[P].add(g),a[U].add(g),l[L].add(m),l[P].add(m),l[U].add(m))}let T=this.groups;T.length===0&&(T=[{start:0,count:e.count}]);for(let L=0,P=T.length;L<P;++L){let U=T[L],k=U.start,W=U.count;for(let I=k,X=k+W;I<X;I+=3)_(e.getX(I+0),e.getX(I+1),e.getX(I+2))}let y=new M,A=new M,w=new M,x=new M;function b(L){w.fromBufferAttribute(s,L),x.copy(w);let P=a[L];y.copy(P),y.sub(w.multiplyScalar(w.dot(P))).normalize(),A.crossVectors(x,P);let k=A.dot(l[L])<0?-1:1;o.setXYZW(L,y.x,y.y,y.z,k)}for(let L=0,P=i.count;L<P;++L)c[L]&&b(L);this._transformed=!0}computeVertexNormals(){let e=this.index,t=this.getAttribute("position");if(t!==void 0){let i=this.getAttribute("normal");if(i===void 0||i.count!==t.count)i=new Sn(new Float32Array(t.count*3),3),this.setAttribute("normal",i);else for(let u=0,f=i.count;u<f;u++)i.setXYZ(u,0,0,0);let s=new M,r=new M,o=new M,a=new M,l=new M,c=new M,h=new M,d=new M;if(e)for(let u=0,f=e.count;u<f;u+=3){let p=e.getX(u+0),v=e.getX(u+1),g=e.getX(u+2);s.fromBufferAttribute(t,p),r.fromBufferAttribute(t,v),o.fromBufferAttribute(t,g),h.subVectors(o,r),d.subVectors(s,r),h.cross(d),a.fromBufferAttribute(i,p),l.fromBufferAttribute(i,v),c.fromBufferAttribute(i,g),a.add(h),l.add(h),c.add(h),i.setXYZ(p,a.x,a.y,a.z),i.setXYZ(v,l.x,l.y,l.z),i.setXYZ(g,c.x,c.y,c.z)}else for(let u=0,f=t.count;u<f;u+=3)s.fromBufferAttribute(t,u+0),r.fromBufferAttribute(t,u+1),o.fromBufferAttribute(t,u+2),h.subVectors(o,r),d.subVectors(s,r),h.cross(d),i.setXYZ(u+0,h.x,h.y,h.z),i.setXYZ(u+1,h.x,h.y,h.z),i.setXYZ(u+2,h.x,h.y,h.z);this.normalizeNormals(),i.needsUpdate=!0}}normalizeNormals(){let e=this.attributes.normal;for(let t=0,i=e.count;t<i;t++)hn.fromBufferAttribute(e,t),hn.normalize(),e.setXYZ(t,hn.x,hn.y,hn.z)}toNonIndexed(){function e(a,l){let c=a.array,h=a.itemSize,d=a.normalized,u=new c.constructor(l.length*h),f=0,p=0;for(let v=0,g=l.length;v<g;v++){a.isInterleavedBufferAttribute?f=l[v]*a.data.stride+a.offset:f=l[v]*h;for(let m=0;m<h;m++)u[p++]=c[f++]}return new Sn(u,h,d)}if(this.index===null)return qe("BufferGeometry.toNonIndexed(): BufferGeometry is already non-indexed."),this;let t=new n,i=this.index.array,s=this.attributes;for(let a in s){let l=s[a],c=e(l,i);t.setAttribute(a,c)}let r=this.morphAttributes;for(let a in r){let l=[],c=r[a];for(let h=0,d=c.length;h<d;h++){let u=c[h],f=e(u,i);l.push(f)}t.morphAttributes[a]=l}t.morphTargetsRelative=this.morphTargetsRelative;let o=this.groups;for(let a=0,l=o.length;a<l;a++){let c=o[a];t.addGroup(c.start,c.count,c.materialIndex)}return t}toJSON(){let e={metadata:{version:4.7,type:"BufferGeometry",generator:"BufferGeometry.toJSON"}};if(e.uuid=this.uuid,e.type=this.parameters!==void 0&&this._transformed===!0?"BufferGeometry":this.type,e.name=this.name,Object.keys(this.userData).length>0&&(e.userData=this.userData),this.parameters!==void 0&&this._transformed!==!0){let l=this.parameters;for(let c in l)l[c]!==void 0&&(e[c]=l[c]);return e}e.data={attributes:{}};let t=this.index;t!==null&&(e.data.index={type:t.array.constructor.name,array:Array.prototype.slice.call(t.array)});let i=this.attributes;for(let l in i){let c=i[l];e.data.attributes[l]=c.toJSON(e.data)}let s={},r=!1;for(let l in this.morphAttributes){let c=this.morphAttributes[l],h=[];for(let d=0,u=c.length;d<u;d++){let f=c[d];h.push(f.toJSON(e.data))}h.length>0&&(s[l]=h,r=!0)}r&&(e.data.morphAttributes=s,e.data.morphTargetsRelative=this.morphTargetsRelative);let o=this.groups;o.length>0&&(e.data.groups=JSON.parse(JSON.stringify(o)));let a=this.boundingSphere;return a!==null&&(e.data.boundingSphere=a.toJSON()),e}clone(){return new this.constructor().copy(this)}copy(e){this.index=null,this.attributes={},this.morphAttributes={},this.groups=[],this.boundingBox=null,this.boundingSphere=null;let t={};this.name=e.name;let i=e.index;i!==null&&this.setIndex(i.clone());let s=e.attributes;for(let c in s){let h=s[c];this.setAttribute(c,h.clone(t))}let r=e.morphAttributes;for(let c in r){let h=[],d=r[c];for(let u=0,f=d.length;u<f;u++)h.push(d[u].clone(t));this.morphAttributes[c]=h}this.morphTargetsRelative=e.morphTargetsRelative;let o=e.groups;for(let c=0,h=o.length;c<h;c++){let d=o[c];this.addGroup(d.start,d.count,d.materialIndex)}let a=e.boundingBox;a!==null&&(this.boundingBox=a.clone());let l=e.boundingSphere;return l!==null&&(this.boundingSphere=l.clone()),this.drawRange.start=e.drawRange.start,this.drawRange.count=e.drawRange.count,this.userData=e.userData,this._transformed=e._transformed,this}dispose(){this.dispatchEvent({type:"dispose"})}};var mh=new M,I0=new M,L0=new Ye,fn=class{constructor(e=new M(1,0,0),t=0){this.isPlane=!0,this.normal=e,this.constant=t}set(e,t){return this.normal.copy(e),this.constant=t,this}setComponents(e,t,i,s){return this.normal.set(e,t,i),this.constant=s,this}setFromNormalAndCoplanarPoint(e,t){return this.normal.copy(e),this.constant=-t.dot(this.normal),this}setFromCoplanarPoints(e,t,i){let s=mh.subVectors(i,t).cross(I0.subVectors(e,t)).normalize();return this.setFromNormalAndCoplanarPoint(s,e),this}copy(e){return this.normal.copy(e.normal),this.constant=e.constant,this}normalize(){let e=1/this.normal.length();return this.normal.multiplyScalar(e),this.constant*=e,this}negate(){return this.constant*=-1,this.normal.negate(),this}distanceToPoint(e){return this.normal.dot(e)+this.constant}distanceToSphere(e){return this.distanceToPoint(e.center)-e.radius}projectPoint(e,t){return t.copy(e).addScaledVector(this.normal,-this.distanceToPoint(e))}intersectLine(e,t,i=!0){let s=e.delta(mh),r=this.normal.dot(s);if(r===0)return this.distanceToPoint(e.start)===0?t.copy(e.start):null;let o=-(e.start.dot(this.normal)+this.constant)/r;return i===!0&&(o<0||o>1)?null:t.copy(e.start).addScaledVector(s,o)}intersectsLine(e){let t=this.distanceToPoint(e.start),i=this.distanceToPoint(e.end);return t<0&&i>0||i<0&&t>0}intersectsBox(e){return e.intersectsPlane(this)}intersectsSphere(e){return e.intersectsPlane(this)}coplanarPoint(e){return e.copy(this.normal).multiplyScalar(-this.constant)}applyMatrix4(e,t){let i=t||L0.getNormalMatrix(e),s=this.coplanarPoint(mh).applyMatrix4(e),r=this.normal.applyMatrix3(i).normalize();return this.constant=-s.dot(r),this}translate(e){return this.constant-=e.dot(this.normal),this}equals(e){return e.normal.equals(this.normal)&&e.constant===this.constant}clone(){return new this.constructor().copy(this)}toJSON(){return{normal:this.normal.toArray(),constant:this.constant}}fromJSON(e){return this.normal.fromArray(e.normal),this.constant=e.constant,this}},N0=0,Ai=class extends wi{constructor(){super(),this.isMaterial=!0,Object.defineProperty(this,"id",{value:N0++}),this.uuid=Yo(),this.name="",this.type="Material",this.blending=vs,this.side=xs,this.vertexColors=!1,this.opacity=1,this.transparent=!1,this.alphaHash=!1,this.blendSrc=Oh,this.blendDst=Bh,this.blendEquation=js,this.blendSrcAlpha=null,this.blendDstAlpha=null,this.blendEquationAlpha=null,this.blendColor=new Ne(0,0,0),this.blendAlpha=0,this.depthFunc=Mr,this.depthTest=!0,this.depthWrite=!0,this.stencilWriteMask=255,this.stencilFunc=Lf,this.stencilRef=0,this.stencilFuncMask=255,this.stencilFail=Va,this.stencilZFail=Va,this.stencilZPass=Va,this.stencilWrite=!1,this.clippingPlanes=null,this.clipIntersection=!1,this.clipShadows=!1,this.shadowSide=null,this.colorWrite=!0,this.precision=null,this.polygonOffset=!1,this.polygonOffsetFactor=0,this.polygonOffsetUnits=0,this.dithering=!1,this.alphaToCoverage=!1,this.premultipliedAlpha=!1,this.forceSinglePass=!1,this.allowOverride=!0,this.visible=!0,this.toneMapped=!0,this.userData={},this.version=0,this._alphaTest=0}get alphaTest(){return this._alphaTest}set alphaTest(e){this._alphaTest>0!=e>0&&this.version++,this._alphaTest=e}onBeforeRender(){}onBeforeCompile(){}customProgramCacheKey(){return this.onBeforeCompile.toString()}setValues(e){if(e!==void 0)for(let t in e){let i=e[t];if(i===void 0){qe(`Material: parameter '${t}' has value of undefined.`);continue}let s=this[t];if(s===void 0){qe(`Material: '${t}' is not a property of THREE.${this.type}.`);continue}s&&s.isColor?s.set(i):s&&s.isVector2&&i&&i.isVector2||s&&s.isEuler&&i&&i.isEuler||s&&s.isVector3&&i&&i.isVector3?s.copy(i):this[t]=i}}toJSON(e){let t=e===void 0||typeof e=="string";t&&(e={textures:{},images:{}});let i={metadata:{version:4.7,type:"Material",generator:"Material.toJSON"}};i.uuid=this.uuid,i.type=this.type,i.blending=this.blending,i.side=this.side,i.shadowSide=this.shadowSide,i.vertexColors=this.vertexColors,i.opacity=this.opacity,i.transparent=this.transparent,i.blendSrc=this.blendSrc,i.blendDst=this.blendDst,i.blendEquation=this.blendEquation,i.blendSrcAlpha=this.blendSrcAlpha,i.blendDstAlpha=this.blendDstAlpha,i.blendEquationAlpha=this.blendEquationAlpha,i.blendColor=this.blendColor.getHex(),i.blendAlpha=this.blendAlpha,i.depthFunc=this.depthFunc,i.depthTest=this.depthTest,i.depthWrite=this.depthWrite,i.colorWrite=this.colorWrite,i.clipIntersection=this.clipIntersection,i.clipShadows=this.clipShadows,i.stencilWriteMask=this.stencilWriteMask,i.stencilFunc=this.stencilFunc,i.stencilRef=this.stencilRef,i.stencilFuncMask=this.stencilFuncMask,i.stencilFail=this.stencilFail,i.stencilZFail=this.stencilZFail,i.stencilZPass=this.stencilZPass,i.stencilWrite=this.stencilWrite,i.polygonOffset=this.polygonOffset,i.polygonOffsetFactor=this.polygonOffsetFactor,i.polygonOffsetUnits=this.polygonOffsetUnits,i.dithering=this.dithering,i.alphaTest=this.alphaTest,i.alphaHash=this.alphaHash,i.alphaToCoverage=this.alphaToCoverage,i.premultipliedAlpha=this.premultipliedAlpha,i.forceSinglePass=this.forceSinglePass,i.allowOverride=this.allowOverride,i.visible=this.visible,i.toneMapped=this.toneMapped,i.name=this.name,this.color&&this.color.isColor&&(i.color=this.color.getHex()),this.roughness!==void 0&&(i.roughness=this.roughness),this.metalness!==void 0&&(i.metalness=this.metalness),this.sheen!==void 0&&(i.sheen=this.sheen),this.sheenColor&&this.sheenColor.isColor&&(i.sheenColor=this.sheenColor.getHex()),this.sheenRoughness!==void 0&&(i.sheenRoughness=this.sheenRoughness),this.emissive&&this.emissive.isColor&&(i.emissive=this.emissive.getHex()),this.emissiveIntensity!==void 0&&(i.emissiveIntensity=this.emissiveIntensity),this.specular&&this.specular.isColor&&(i.specular=this.specular.getHex()),this.specularIntensity!==void 0&&(i.specularIntensity=this.specularIntensity),this.specularColor&&this.specularColor.isColor&&(i.specularColor=this.specularColor.getHex()),this.shininess!==void 0&&(i.shininess=this.shininess),this.clearcoat!==void 0&&(i.clearcoat=this.clearcoat),this.clearcoatRoughness!==void 0&&(i.clearcoatRoughness=this.clearcoatRoughness),this.diffuseRoughness!==void 0&&(i.diffuseRoughness=this.diffuseRoughness),this.diffuseRoughnessMap&&this.diffuseRoughnessMap.isTexture&&(i.diffuseRoughnessMap=this.diffuseRoughnessMap.toJSON(e).uuid),this.clearcoatMap&&this.clearcoatMap.isTexture&&(i.clearcoatMap=this.clearcoatMap.toJSON(e).uuid),this.clearcoatRoughnessMap&&this.clearcoatRoughnessMap.isTexture&&(i.clearcoatRoughnessMap=this.clearcoatRoughnessMap.toJSON(e).uuid),this.clearcoatNormalMap&&this.clearcoatNormalMap.isTexture&&(i.clearcoatNormalMap=this.clearcoatNormalMap.toJSON(e).uuid,i.clearcoatNormalScale=this.clearcoatNormalScale.toArray()),this.sheenColorMap&&this.sheenColorMap.isTexture&&(i.sheenColorMap=this.sheenColorMap.toJSON(e).uuid),this.sheenRoughnessMap&&this.sheenRoughnessMap.isTexture&&(i.sheenRoughnessMap=this.sheenRoughnessMap.toJSON(e).uuid),this.dispersion!==void 0&&(i.dispersion=this.dispersion),this.retroreflectivity!==void 0&&(i.retroreflectivity=this.retroreflectivity),this.iridescence!==void 0&&(i.iridescence=this.iridescence),this.iridescenceIOR!==void 0&&(i.iridescenceIOR=this.iridescenceIOR),this.iridescenceThicknessMinimum!==void 0&&(i.iridescenceThicknessMinimum=this.iridescenceThicknessMinimum),this.iridescenceThicknessMaximum!==void 0&&(i.iridescenceThicknessMaximum=this.iridescenceThicknessMaximum),this.iridescenceMap&&this.iridescenceMap.isTexture&&(i.iridescenceMap=this.iridescenceMap.toJSON(e).uuid),this.iridescenceThicknessMap&&this.iridescenceThicknessMap.isTexture&&(i.iridescenceThicknessMap=this.iridescenceThicknessMap.toJSON(e).uuid),this.anisotropy!==void 0&&(i.anisotropy=this.anisotropy),this.anisotropyRotation!==void 0&&(i.anisotropyRotation=this.anisotropyRotation),this.anisotropyMap&&this.anisotropyMap.isTexture&&(i.anisotropyMap=this.anisotropyMap.toJSON(e).uuid),this.map&&this.map.isTexture&&(i.map=this.map.toJSON(e).uuid),this.matcap&&this.matcap.isTexture&&(i.matcap=this.matcap.toJSON(e).uuid),this.alphaMap&&this.alphaMap.isTexture&&(i.alphaMap=this.alphaMap.toJSON(e).uuid),this.lightMap&&this.lightMap.isTexture&&(i.lightMap=this.lightMap.toJSON(e).uuid,i.lightMapIntensity=this.lightMapIntensity),this.aoMap&&this.aoMap.isTexture&&(i.aoMap=this.aoMap.toJSON(e).uuid,i.aoMapIntensity=this.aoMapIntensity),this.bumpMap&&this.bumpMap.isTexture&&(i.bumpMap=this.bumpMap.toJSON(e).uuid,i.bumpScale=this.bumpScale),this.normalMap&&this.normalMap.isTexture&&(i.normalMap=this.normalMap.toJSON(e).uuid,i.normalMapType=this.normalMapType,i.normalScale=this.normalScale.toArray()),this.displacementMap&&this.displacementMap.isTexture&&(i.displacementMap=this.displacementMap.toJSON(e).uuid,i.displacementScale=this.displacementScale,i.displacementBias=this.displacementBias),this.roughnessMap&&this.roughnessMap.isTexture&&(i.roughnessMap=this.roughnessMap.toJSON(e).uuid),this.metalnessMap&&this.metalnessMap.isTexture&&(i.metalnessMap=this.metalnessMap.toJSON(e).uuid),this.emissiveMap&&this.emissiveMap.isTexture&&(i.emissiveMap=this.emissiveMap.toJSON(e).uuid),this.specularMap&&this.specularMap.isTexture&&(i.specularMap=this.specularMap.toJSON(e).uuid),this.specularIntensityMap&&this.specularIntensityMap.isTexture&&(i.specularIntensityMap=this.specularIntensityMap.toJSON(e).uuid),this.specularColorMap&&this.specularColorMap.isTexture&&(i.specularColorMap=this.specularColorMap.toJSON(e).uuid),this.envMap&&this.envMap.isTexture&&(i.envMap=this.envMap.toJSON(e).uuid,this.combine!==void 0&&(i.combine=this.combine)),this.envMapRotation!==void 0&&(i.envMapRotation=this.envMapRotation.toArray()),this.envMapIntensity!==void 0&&(i.envMapIntensity=this.envMapIntensity),this.reflectivity!==void 0&&(i.reflectivity=this.reflectivity),this.refractionRatio!==void 0&&(i.refractionRatio=this.refractionRatio),this.gradientMap&&this.gradientMap.isTexture&&(i.gradientMap=this.gradientMap.toJSON(e).uuid),this.transmission!==void 0&&(i.transmission=this.transmission),this.transmissionMap&&this.transmissionMap.isTexture&&(i.transmissionMap=this.transmissionMap.toJSON(e).uuid),this.thickness!==void 0&&(i.thickness=this.thickness),this.thicknessMap&&this.thicknessMap.isTexture&&(i.thicknessMap=this.thicknessMap.toJSON(e).uuid),this.attenuationDistance!==void 0&&(i.attenuationDistance=this.attenuationDistance),this.attenuationColor!==void 0&&(i.attenuationColor=this.attenuationColor.getHex()),this.size!==void 0&&(i.size=this.size),this.sizeAttenuation!==void 0&&(i.sizeAttenuation=this.sizeAttenuation),Array.isArray(this.clippingPlanes)&&this.clippingPlanes.length>0&&(i.clippingPlanes=this.clippingPlanes.map(r=>r.toJSON())),this.rotation!==void 0&&(i.rotation=this.rotation),this.depthPacking!==void 0&&(i.depthPacking=this.depthPacking),this.linewidth!==void 0&&(i.linewidth=this.linewidth),this.linecap!==void 0&&(i.linecap=this.linecap),this.linejoin!==void 0&&(i.linejoin=this.linejoin),this.dashSize!==void 0&&(i.dashSize=this.dashSize),this.gapSize!==void 0&&(i.gapSize=this.gapSize),this.scale!==void 0&&(i.scale=this.scale),this.wireframe!==void 0&&(i.wireframe=this.wireframe),this.wireframeLinewidth!==void 0&&(i.wireframeLinewidth=this.wireframeLinewidth),this.wireframeLinecap!==void 0&&(i.wireframeLinecap=this.wireframeLinecap),this.wireframeLinejoin!==void 0&&(i.wireframeLinejoin=this.wireframeLinejoin),this.flatShading!==void 0&&(i.flatShading=this.flatShading),this.fog!==void 0&&(i.fog=this.fog),Object.keys(this.userData).length>0&&(i.userData=this.userData);function s(r){let o=[];for(let a in r){let l=r[a];delete l.metadata,o.push(l)}return o}if(t){let r=s(e.textures),o=s(e.images);r.length>0&&(i.textures=r),o.length>0&&(i.images=o)}return i}fromJSON(e,t){if(e.uuid!==void 0&&(this.uuid=e.uuid),e.name!==void 0&&(this.name=e.name),e.color!==void 0&&this.color!==void 0&&this.color.setHex(e.color),e.roughness!==void 0&&(this.roughness=e.roughness),e.metalness!==void 0&&(this.metalness=e.metalness),e.sheen!==void 0&&(this.sheen=e.sheen),e.sheenColor!==void 0&&(this.sheenColor=new Ne().setHex(e.sheenColor)),e.sheenRoughness!==void 0&&(this.sheenRoughness=e.sheenRoughness),e.emissive!==void 0&&this.emissive!==void 0&&this.emissive.setHex(e.emissive),e.specular!==void 0&&this.specular!==void 0&&this.specular.setHex(e.specular),e.specularIntensity!==void 0&&(this.specularIntensity=e.specularIntensity),e.specularColor!==void 0&&this.specularColor!==void 0&&this.specularColor.setHex(e.specularColor),e.shininess!==void 0&&(this.shininess=e.shininess),e.clearcoat!==void 0&&(this.clearcoat=e.clearcoat),e.clearcoatRoughness!==void 0&&(this.clearcoatRoughness=e.clearcoatRoughness),e.diffuseRoughness!==void 0&&(this.diffuseRoughness=e.diffuseRoughness),e.dispersion!==void 0&&(this.dispersion=e.dispersion),e.retroreflectivity!==void 0&&(this.retroreflectivity=e.retroreflectivity),e.iridescence!==void 0&&(this.iridescence=e.iridescence),e.iridescenceIOR!==void 0&&(this.iridescenceIOR=e.iridescenceIOR),e.iridescenceThicknessMinimum!==void 0&&(this.iridescenceThicknessMinimum=e.iridescenceThicknessMinimum),e.iridescenceThicknessMaximum!==void 0&&(this.iridescenceThicknessMaximum=e.iridescenceThicknessMaximum),e.iridescenceThicknessRange!==void 0&&(this.iridescenceThicknessMinimum=e.iridescenceThicknessRange[0],this.iridescenceThicknessMaximum=e.iridescenceThicknessRange[1]),e.transmission!==void 0&&(this.transmission=e.transmission),e.thickness!==void 0&&(this.thickness=e.thickness),e.attenuationDistance!==void 0&&(this.attenuationDistance=e.attenuationDistance),e.attenuationColor!==void 0&&this.attenuationColor!==void 0&&this.attenuationColor.setHex(e.attenuationColor),e.anisotropy!==void 0&&(this.anisotropy=e.anisotropy),e.anisotropyRotation!==void 0&&(this.anisotropyRotation=e.anisotropyRotation),e.fog!==void 0&&(this.fog=e.fog),e.flatShading!==void 0&&(this.flatShading=e.flatShading),e.blending!==void 0&&(this.blending=e.blending),e.combine!==void 0&&(this.combine=e.combine),e.side!==void 0&&(this.side=e.side),e.shadowSide!==void 0&&(this.shadowSide=e.shadowSide),e.opacity!==void 0&&(this.opacity=e.opacity),e.transparent!==void 0&&(this.transparent=e.transparent),e.alphaTest!==void 0&&(this.alphaTest=e.alphaTest),e.alphaHash!==void 0&&(this.alphaHash=e.alphaHash),e.depthFunc!==void 0&&(this.depthFunc=e.depthFunc),e.depthTest!==void 0&&(this.depthTest=e.depthTest),e.depthWrite!==void 0&&(this.depthWrite=e.depthWrite),e.colorWrite!==void 0&&(this.colorWrite=e.colorWrite),e.clippingPlanes!==void 0&&(this.clippingPlanes=e.clippingPlanes.map(i=>new fn().fromJSON(i))),e.clipIntersection!==void 0&&(this.clipIntersection=e.clipIntersection),e.clipShadows!==void 0&&(this.clipShadows=e.clipShadows),e.depthPacking!==void 0&&(this.depthPacking=e.depthPacking),e.blendSrc!==void 0&&(this.blendSrc=e.blendSrc),e.blendDst!==void 0&&(this.blendDst=e.blendDst),e.blendEquation!==void 0&&(this.blendEquation=e.blendEquation),e.blendSrcAlpha!==void 0&&(this.blendSrcAlpha=e.blendSrcAlpha),e.blendDstAlpha!==void 0&&(this.blendDstAlpha=e.blendDstAlpha),e.blendEquationAlpha!==void 0&&(this.blendEquationAlpha=e.blendEquationAlpha),e.blendColor!==void 0&&this.blendColor!==void 0&&this.blendColor.setHex(e.blendColor),e.blendAlpha!==void 0&&(this.blendAlpha=e.blendAlpha),e.stencilWriteMask!==void 0&&(this.stencilWriteMask=e.stencilWriteMask),e.stencilFunc!==void 0&&(this.stencilFunc=e.stencilFunc),e.stencilRef!==void 0&&(this.stencilRef=e.stencilRef),e.stencilFuncMask!==void 0&&(this.stencilFuncMask=e.stencilFuncMask),e.stencilFail!==void 0&&(this.stencilFail=e.stencilFail),e.stencilZFail!==void 0&&(this.stencilZFail=e.stencilZFail),e.stencilZPass!==void 0&&(this.stencilZPass=e.stencilZPass),e.stencilWrite!==void 0&&(this.stencilWrite=e.stencilWrite),e.wireframe!==void 0&&(this.wireframe=e.wireframe),e.wireframeLinewidth!==void 0&&(this.wireframeLinewidth=e.wireframeLinewidth),e.wireframeLinecap!==void 0&&(this.wireframeLinecap=e.wireframeLinecap),e.wireframeLinejoin!==void 0&&(this.wireframeLinejoin=e.wireframeLinejoin),e.rotation!==void 0&&(this.rotation=e.rotation),e.linewidth!==void 0&&(this.linewidth=e.linewidth),e.linecap!==void 0&&(this.linecap=e.linecap),e.linejoin!==void 0&&(this.linejoin=e.linejoin),e.dashSize!==void 0&&(this.dashSize=e.dashSize),e.gapSize!==void 0&&(this.gapSize=e.gapSize),e.scale!==void 0&&(this.scale=e.scale),e.polygonOffset!==void 0&&(this.polygonOffset=e.polygonOffset),e.polygonOffsetFactor!==void 0&&(this.polygonOffsetFactor=e.polygonOffsetFactor),e.polygonOffsetUnits!==void 0&&(this.polygonOffsetUnits=e.polygonOffsetUnits),e.dithering!==void 0&&(this.dithering=e.dithering),e.alphaToCoverage!==void 0&&(this.alphaToCoverage=e.alphaToCoverage),e.premultipliedAlpha!==void 0&&(this.premultipliedAlpha=e.premultipliedAlpha),e.forceSinglePass!==void 0&&(this.forceSinglePass=e.forceSinglePass),e.allowOverride!==void 0&&(this.allowOverride=e.allowOverride),e.visible!==void 0&&(this.visible=e.visible),e.toneMapped!==void 0&&(this.toneMapped=e.toneMapped),e.userData!==void 0&&(this.userData=e.userData),e.vertexColors!==void 0&&(typeof e.vertexColors=="number"?this.vertexColors=e.vertexColors>0:this.vertexColors=e.vertexColors),e.size!==void 0&&(this.size=e.size),e.sizeAttenuation!==void 0&&(this.sizeAttenuation=e.sizeAttenuation),e.map!==void 0&&(this.map=t[e.map]||null),e.matcap!==void 0&&(this.matcap=t[e.matcap]||null),e.alphaMap!==void 0&&(this.alphaMap=t[e.alphaMap]||null),e.bumpMap!==void 0&&(this.bumpMap=t[e.bumpMap]||null),e.bumpScale!==void 0&&(this.bumpScale=e.bumpScale),e.normalMap!==void 0&&(this.normalMap=t[e.normalMap]||null),e.normalMapType!==void 0&&(this.normalMapType=e.normalMapType),e.normalScale!==void 0){let i=e.normalScale;Array.isArray(i)===!1&&(i=[i,i]),this.normalScale=new ce().fromArray(i)}return e.displacementMap!==void 0&&(this.displacementMap=t[e.displacementMap]||null),e.displacementScale!==void 0&&(this.displacementScale=e.displacementScale),e.displacementBias!==void 0&&(this.displacementBias=e.displacementBias),e.roughnessMap!==void 0&&(this.roughnessMap=t[e.roughnessMap]||null),e.metalnessMap!==void 0&&(this.metalnessMap=t[e.metalnessMap]||null),e.emissiveMap!==void 0&&(this.emissiveMap=t[e.emissiveMap]||null),e.emissiveIntensity!==void 0&&(this.emissiveIntensity=e.emissiveIntensity),e.specularMap!==void 0&&(this.specularMap=t[e.specularMap]||null),e.specularIntensityMap!==void 0&&(this.specularIntensityMap=t[e.specularIntensityMap]||null),e.specularColorMap!==void 0&&(this.specularColorMap=t[e.specularColorMap]||null),e.envMap!==void 0&&(this.envMap=t[e.envMap]||null),e.envMapRotation!==void 0&&this.envMapRotation.fromArray(e.envMapRotation),e.envMapIntensity!==void 0&&(this.envMapIntensity=e.envMapIntensity),e.reflectivity!==void 0&&(this.reflectivity=e.reflectivity),e.refractionRatio!==void 0&&(this.refractionRatio=e.refractionRatio),e.lightMap!==void 0&&(this.lightMap=t[e.lightMap]||null),e.lightMapIntensity!==void 0&&(this.lightMapIntensity=e.lightMapIntensity),e.aoMap!==void 0&&(this.aoMap=t[e.aoMap]||null),e.aoMapIntensity!==void 0&&(this.aoMapIntensity=e.aoMapIntensity),e.gradientMap!==void 0&&(this.gradientMap=t[e.gradientMap]||null),e.clearcoatMap!==void 0&&(this.clearcoatMap=t[e.clearcoatMap]||null),e.clearcoatRoughnessMap!==void 0&&(this.clearcoatRoughnessMap=t[e.clearcoatRoughnessMap]||null),e.clearcoatNormalMap!==void 0&&(this.clearcoatNormalMap=t[e.clearcoatNormalMap]||null),e.clearcoatNormalScale!==void 0&&(this.clearcoatNormalScale=new ce().fromArray(e.clearcoatNormalScale)),e.diffuseRoughnessMap!==void 0&&(this.diffuseRoughnessMap=t[e.diffuseRoughnessMap]||null),e.iridescenceMap!==void 0&&(this.iridescenceMap=t[e.iridescenceMap]||null),e.iridescenceThicknessMap!==void 0&&(this.iridescenceThicknessMap=t[e.iridescenceThicknessMap]||null),e.transmissionMap!==void 0&&(this.transmissionMap=t[e.transmissionMap]||null),e.thicknessMap!==void 0&&(this.thicknessMap=t[e.thicknessMap]||null),e.anisotropyMap!==void 0&&(this.anisotropyMap=t[e.anisotropyMap]||null),e.sheenColorMap!==void 0&&(this.sheenColorMap=t[e.sheenColorMap]||null),e.sheenRoughnessMap!==void 0&&(this.sheenRoughnessMap=t[e.sheenRoughnessMap]||null),this}clone(){return new this.constructor().copy(this)}copy(e){this.name=e.name,this.blending=e.blending,this.side=e.side,this.vertexColors=e.vertexColors,this.opacity=e.opacity,this.transparent=e.transparent,this.blendSrc=e.blendSrc,this.blendDst=e.blendDst,this.blendEquation=e.blendEquation,this.blendSrcAlpha=e.blendSrcAlpha,this.blendDstAlpha=e.blendDstAlpha,this.blendEquationAlpha=e.blendEquationAlpha,this.blendColor.copy(e.blendColor),this.blendAlpha=e.blendAlpha,this.depthFunc=e.depthFunc,this.depthTest=e.depthTest,this.depthWrite=e.depthWrite,this.stencilWriteMask=e.stencilWriteMask,this.stencilFunc=e.stencilFunc,this.stencilRef=e.stencilRef,this.stencilFuncMask=e.stencilFuncMask,this.stencilFail=e.stencilFail,this.stencilZFail=e.stencilZFail,this.stencilZPass=e.stencilZPass,this.stencilWrite=e.stencilWrite;let t=e.clippingPlanes,i=null;if(t!==null){let s=t.length;i=new Array(s);for(let r=0;r!==s;++r)i[r]=t[r].clone()}return this.clippingPlanes=i,this.clipIntersection=e.clipIntersection,this.clipShadows=e.clipShadows,this.shadowSide=e.shadowSide,this.colorWrite=e.colorWrite,this.precision=e.precision,this.polygonOffset=e.polygonOffset,this.polygonOffsetFactor=e.polygonOffsetFactor,this.polygonOffsetUnits=e.polygonOffsetUnits,this.dithering=e.dithering,this.alphaTest=e.alphaTest,this.alphaHash=e.alphaHash,this.alphaToCoverage=e.alphaToCoverage,this.premultipliedAlpha=e.premultipliedAlpha,this.forceSinglePass=e.forceSinglePass,this.allowOverride=e.allowOverride,this.visible=e.visible,this.toneMapped=e.toneMapped,this.userData=JSON.parse(JSON.stringify(e.userData)),this}dispose(){this.dispatchEvent({type:"dispose"})}set needsUpdate(e){e===!0&&this.version++}};var zi=new M,gh=new M,Sa=new M,Ea=new M,Vs=class{constructor(e=new M,t=new M(0,0,-1)){this.origin=e,this.direction=t}set(e,t){return this.origin.copy(e),this.direction.copy(t),this}copy(e){return this.origin.copy(e.origin),this.direction.copy(e.direction),this}at(e,t){return t.copy(this.origin).addScaledVector(this.direction,e)}lookAt(e){return this.direction.copy(e).sub(this.origin).normalize(),this}recast(e){return this.origin.copy(this.at(e,zi)),this}closestPointToPoint(e,t){t.subVectors(e,this.origin);let i=t.dot(this.direction);return i<0?t.copy(this.origin):t.copy(this.origin).addScaledVector(this.direction,i)}distanceToPoint(e){return Math.sqrt(this.distanceSqToPoint(e))}distanceSqToPoint(e){let t=zi.subVectors(e,this.origin).dot(this.direction);return t<0?this.origin.distanceToSquared(e):(zi.copy(this.origin).addScaledVector(this.direction,t),zi.distanceToSquared(e))}distanceSqToSegment(e,t,i,s){gh.copy(e).add(t).multiplyScalar(.5),Sa.copy(t).sub(e).normalize(),Ea.copy(this.origin).sub(gh);let r=e.distanceTo(t)*.5,o=-this.direction.dot(Sa),a=Ea.dot(this.direction),l=-Ea.dot(Sa),c=Ea.lengthSq(),h=Math.abs(1-o*o),d,u,f,p;if(h>0)if(d=o*l-a,u=o*a-l,p=r*h,d>=0)if(u>=-p)if(u<=p){let v=1/h;d*=v,u*=v,f=d*(d+o*u+2*a)+u*(o*d+u+2*l)+c}else u=r,d=Math.max(0,-(o*u+a)),f=-d*d+u*(u+2*l)+c;else u=-r,d=Math.max(0,-(o*u+a)),f=-d*d+u*(u+2*l)+c;else u<=-p?(d=Math.max(0,-(-o*r+a)),u=d>0?-r:Math.min(Math.max(-r,-l),r),f=-d*d+u*(u+2*l)+c):u<=p?(d=0,u=Math.min(Math.max(-r,-l),r),f=u*(u+2*l)+c):(d=Math.max(0,-(o*r+a)),u=d>0?r:Math.min(Math.max(-r,-l),r),f=-d*d+u*(u+2*l)+c);else u=o>0?-r:r,d=Math.max(0,-(o*u+a)),f=-d*d+u*(u+2*l)+c;return i&&i.copy(this.origin).addScaledVector(this.direction,d),s&&s.copy(gh).addScaledVector(Sa,u),f}intersectSphere(e,t){if(e.radius<0)return null;zi.subVectors(e.center,this.origin);let i=zi.dot(this.direction),s=zi.dot(zi)-i*i,r=e.radius*e.radius;if(s>r)return null;let o=Math.sqrt(r-s),a=i-o,l=i+o;return l<0?null:a<0?this.at(l,t):this.at(a,t)}intersectsSphere(e){return e.radius<0?!1:this.distanceSqToPoint(e.center)<=e.radius*e.radius}distanceToPlane(e){let t=e.normal.dot(this.direction);if(t===0)return e.distanceToPoint(this.origin)===0?0:null;let i=-(this.origin.dot(e.normal)+e.constant)/t;return i>=0?i:null}intersectPlane(e,t){let i=this.distanceToPlane(e);return i===null?null:this.at(i,t)}intersectsPlane(e){let t=e.distanceToPoint(this.origin);return t===0||e.normal.dot(this.direction)*t<0}intersectBox(e,t){let i,s,r,o,a,l,c=1/this.direction.x,h=1/this.direction.y,d=1/this.direction.z,u=this.origin;return c>=0?(i=(e.min.x-u.x)*c,s=(e.max.x-u.x)*c):(i=(e.max.x-u.x)*c,s=(e.min.x-u.x)*c),h>=0?(r=(e.min.y-u.y)*h,o=(e.max.y-u.y)*h):(r=(e.max.y-u.y)*h,o=(e.min.y-u.y)*h),i>o||r>s||((r>i||isNaN(i))&&(i=r),(o<s||isNaN(s))&&(s=o),d>=0?(a=(e.min.z-u.z)*d,l=(e.max.z-u.z)*d):(a=(e.max.z-u.z)*d,l=(e.min.z-u.z)*d),i>l||a>s)||((a>i||i!==i)&&(i=a),(l<s||s!==s)&&(s=l),s<0)?null:this.at(i>=0?i:s,t)}intersectsBox(e){return this.intersectBox(e,zi)!==null}intersectTriangle(e,t,i,s,r){let o=this.origin,a=this.direction,l=a.x,c=a.y,h=a.z,d=e.x-o.x,u=e.y-o.y,f=e.z-o.z,p=t.x-o.x,v=t.y-o.y,g=t.z-o.z,m=i.x-o.x,_=i.y-o.y,T=i.z-o.z,y=Math.abs(l),A=Math.abs(c),w=Math.abs(h),x,b,L,P,U,k,W,I,X,J,q,re;if(y>=A&&y>=w?(L=l,k=d,X=p,re=m,l>=0?(x=c,b=h,P=u,U=f,W=v,I=g,J=_,q=T):(x=h,b=c,P=f,U=u,W=g,I=v,J=T,q=_)):A>=w?(L=c,k=u,X=v,re=_,c>=0?(x=h,b=l,P=f,U=d,W=g,I=p,J=T,q=m):(x=l,b=h,P=d,U=f,W=p,I=g,J=m,q=T)):(L=h,k=f,X=g,re=T,h>=0?(x=l,b=c,P=d,U=u,W=p,I=v,J=m,q=_):(x=c,b=l,P=u,U=d,W=v,I=p,J=_,q=m)),L===0)return null;let Z=x/L,ne=b/L,oe=1/L,Le=P-Z*k,Ge=U-ne*k,Q=W-Z*X,we=I-ne*X,De=J-Z*re,Ie=q-ne*re,ge=De*we-Ie*Q,We=Le*Ie-Ge*De,Rt=Q*Ge-we*Le;if(s){if(ge<0||We<0||Rt<0)return null}else if((ge<0||We<0||Rt<0)&&(ge>0||We>0||Rt>0))return null;let Ve=ge+We+Rt;if(Ve===0)return null;let at=oe*(ge*k+We*X+Rt*re);return(Ve>0?at<0:at>0)?null:this.at(at/Ve,r)}applyMatrix4(e){return this.origin.applyMatrix4(e),this.direction.transformDirection(e),this}equals(e){return e.origin.equals(this.origin)&&e.direction.equals(this.direction)}clone(){return new this.constructor().copy(this)}},En=class extends Ai{constructor(e){super(),this.isMeshBasicMaterial=!0,this.type="MeshBasicMaterial",this.color=new Ne(16777215),this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.specularMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Gt,this.combine=kh,this.reflectivity=1,this.refractionRatio=.98,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap="round",this.wireframeLinejoin="round",this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.specularMap=e.specularMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.combine=e.combine,this.reflectivity=e.reflectivity,this.refractionRatio=e.refractionRatio,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.fog=e.fog,this}},Fd=new Ce,ks=new Vs,wa=new Ti,Ud=new M,Ta=new M,Aa=new M,Ra=new M,xh=new M,Ca=new M,Od=new M,Pa=new M,me=class extends Kt{constructor(e=new ut,t=new En){super(),this.isMesh=!0,this.type="Mesh",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.count=1,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),e.morphTargetInfluences!==void 0?this.morphTargetInfluences=e.morphTargetInfluences.slice():this.morphTargetInfluences=void 0,e.morphTargetDictionary!==void 0?this.morphTargetDictionary=Object.assign({},e.morphTargetDictionary):this.morphTargetDictionary=void 0,this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}updateMorphTargets(){let t=this.geometry.morphAttributes,i=Object.keys(t);if(i.length>0){let s=t[i[0]];if(s!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let r=0,o=s.length;r<o;r++){let a=s[r].name||String(r);this.morphTargetInfluences.push(0),this.morphTargetDictionary[a]=r}}}}getVertexPosition(e,t){let i=this.geometry,s=i.attributes.position,r=i.morphAttributes.position,o=i.morphTargetsRelative;t.fromBufferAttribute(s,e);let a=this.morphTargetInfluences;if(r&&a){Ca.set(0,0,0);for(let l=0,c=r.length;l<c;l++){let h=a[l],d=r[l];h!==0&&(xh.fromBufferAttribute(d,e),o?Ca.addScaledVector(xh,h):Ca.addScaledVector(xh.sub(t),h))}t.add(Ca)}return t}intersectsFrustum(e){return e.intersectsObject(this)}raycast(e,t){let i=this.geometry,s=this.material,r=this.matrixWorld;s!==void 0&&(i.boundingSphere===null&&i.computeBoundingSphere(),wa.copy(i.boundingSphere),wa.applyMatrix4(r),ks.copy(e.ray).recast(e.near),!(wa.containsPoint(ks.origin)===!1&&(ks.intersectSphere(wa,Ud)===null||ks.origin.distanceToSquared(Ud)>(e.far-e.near)**2))&&(Fd.copy(r).invert(),ks.copy(e.ray).applyMatrix4(Fd),!(i.boundingBox!==null&&ks.intersectsBox(i.boundingBox)===!1)&&this._computeIntersections(e,t,ks)))}_computeIntersections(e,t,i){let s,r=this.geometry,o=this.material,a=r.index,l=r.attributes.position,c=r.attributes.uv,h=r.attributes.uv1,d=r.attributes.normal,u=r.groups,f=r.drawRange;if(a!==null)if(Array.isArray(o))for(let p=0,v=u.length;p<v;p++){let g=u[p],m=o[g.materialIndex],_=Math.max(g.start,f.start),T=Math.min(a.count,Math.min(g.start+g.count,f.start+f.count));for(let y=_,A=T;y<A;y+=3){let w=a.getX(y),x=a.getX(y+1),b=a.getX(y+2);s=Ia(this,m,e,i,c,h,d,w,x,b),s&&(s.faceIndex=Math.floor(y/3),s.face.materialIndex=g.materialIndex,t.push(s))}}else{let p=Math.max(0,f.start),v=Math.min(a.count,f.start+f.count);for(let g=p,m=v;g<m;g+=3){let _=a.getX(g),T=a.getX(g+1),y=a.getX(g+2);s=Ia(this,o,e,i,c,h,d,_,T,y),s&&(s.faceIndex=Math.floor(g/3),t.push(s))}}else if(l!==void 0)if(Array.isArray(o))for(let p=0,v=u.length;p<v;p++){let g=u[p],m=o[g.materialIndex],_=Math.max(g.start,f.start),T=Math.min(l.count,Math.min(g.start+g.count,f.start+f.count));for(let y=_,A=T;y<A;y+=3){let w=y,x=y+1,b=y+2;s=Ia(this,m,e,i,c,h,d,w,x,b),s&&(s.faceIndex=Math.floor(y/3),s.face.materialIndex=g.materialIndex,t.push(s))}}else{let p=Math.max(0,f.start),v=Math.min(l.count,f.start+f.count);for(let g=p,m=v;g<m;g+=3){let _=g,T=g+1,y=g+2;s=Ia(this,o,e,i,c,h,d,_,T,y),s&&(s.faceIndex=Math.floor(g/3),t.push(s))}}}};function D0(n,e,t,i,s,r,o,a){let l;if(e.side===Wt?l=i.intersectTriangle(o,r,s,!0,a):l=i.intersectTriangle(s,r,o,e.side===xs,a),l===null)return null;Pa.copy(a),Pa.applyMatrix4(n.matrixWorld);let c=t.ray.origin.distanceTo(Pa);return c<t.near||c>t.far?null:{distance:c,point:Pa.clone(),object:n}}function Ia(n,e,t,i,s,r,o,a,l,c){n.getVertexPosition(a,Ta),n.getVertexPosition(l,Aa),n.getVertexPosition(c,Ra);let h=D0(n,e,t,i,Ta,Aa,Ra,Od);if(h){let d=new M;hs.getBarycoord(Od,Ta,Aa,Ra,d),s&&(h.uv=hs.getInterpolatedAttribute(s,a,l,c,d,new ce)),r&&(h.uv1=hs.getInterpolatedAttribute(r,a,l,c,d,new ce)),o&&(h.normal=hs.getInterpolatedAttribute(o,a,l,c,d,new M),h.normal.dot(i.direction)>0&&h.normal.multiplyScalar(-1));let u={a,b:l,c,normal:new M,materialIndex:0};hs.getNormal(Ta,Aa,Ra,u.normal),h.face=u,h.barycoord=d}return h}var Gi=class extends Ln{constructor(e=null,t=1,i=1,s,r,o,a,l,c=jt,h=jt,d,u){super(null,o,a,l,c,h,s,r,d,u),this.isDataTexture=!0,this.image={data:e,width:t,height:i},this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}};var Gs=class extends Sn{constructor(e,t,i,s=1){super(e,t,i),this.isInstancedBufferAttribute=!0,this.meshPerAttribute=s}copy(e){return super.copy(e),this.meshPerAttribute=e.meshPerAttribute,this}toJSON(){let e=super.toJSON();return e.meshPerAttribute=this.meshPerAttribute,e.isInstancedBufferAttribute=!0,e}},gr=new Ce,Bd=new Ce,La=[],kd=new qn,F0=new Ce,oo=new me,ao=new Ti,Ws=class extends me{constructor(e,t,i){super(e,t),this.isInstancedMesh=!0,this.instanceMatrix=new Gs(new Float32Array(i*16),16),this.instanceColor=null,this.morphTexture=null,this.count=i,this.boundingBox=null,this.boundingSphere=null;for(let s=0;s<i;s++)this.setMatrixAt(s,F0)}computeBoundingBox(){let e=this.geometry,t=this.count;this.boundingBox===null&&(this.boundingBox=new qn),e.boundingBox===null&&e.computeBoundingBox(),this.boundingBox.makeEmpty();for(let i=0;i<t;i++)this.getMatrixAt(i,gr),kd.copy(e.boundingBox).applyMatrix4(gr),this.boundingBox.union(kd)}computeBoundingSphere(){let e=this.geometry,t=this.count;this.boundingSphere===null&&(this.boundingSphere=new Ti),e.boundingSphere===null&&e.computeBoundingSphere(),this.boundingSphere.makeEmpty();for(let i=0;i<t;i++)this.getMatrixAt(i,gr),ao.copy(e.boundingSphere).applyMatrix4(gr),this.boundingSphere.union(ao)}copy(e,t){return super.copy(e,t),this.instanceMatrix.copy(e.instanceMatrix),this.morphTexture=e.morphTexture!==null?e.morphTexture.clone():null,this.instanceColor=e.instanceColor!==null?e.instanceColor.clone():null,this.count=e.count,this.boundingBox=e.boundingBox!==null?e.boundingBox.clone():null,this.boundingSphere=e.boundingSphere!==null?e.boundingSphere.clone():null,this}getColorAt(e,t){return this.instanceColor===null?t.setRGB(1,1,1):t.fromArray(this.instanceColor.array,e*3)}getMatrixAt(e,t){return t.fromArray(this.instanceMatrix.array,e*16)}getMorphAt(e,t){let i=t.morphTargetInfluences,s=this.morphTexture.source.data.data,r=i.length+1,o=e*r+1;for(let a=0;a<i.length;a++)i[a]=s[o+a]}raycast(e,t){let i=this.matrixWorld,s=this.count;if(oo.geometry=this.geometry,oo.material=this.material,oo.material!==void 0&&(this.boundingSphere===null&&this.computeBoundingSphere(),ao.copy(this.boundingSphere),ao.applyMatrix4(i),e.ray.intersectsSphere(ao)!==!1))for(let r=0;r<s;r++){this.getMatrixAt(r,gr),Bd.multiplyMatrices(i,gr),oo.matrixWorld=Bd,oo.raycast(e,La);for(let o=0,a=La.length;o<a;o++){let l=La[o];l.instanceId=r,l.object=this,t.push(l)}La.length=0}}setColorAt(e,t){return this.instanceColor===null&&(this.instanceColor=new Gs(new Float32Array(this.instanceMatrix.count*3).fill(1),3)),t.toArray(this.instanceColor.array,e*3),this}setMatrixAt(e,t){return t.toArray(this.instanceMatrix.array,e*16),this}setMorphAt(e,t){let i=t.morphTargetInfluences,s=i.length+1;this.morphTexture===null&&(this.morphTexture=new Gi(new Float32Array(s*this.count),s,this.count,Il,Hn));let r=this.morphTexture.source.data.data,o=0;for(let c=0;c<i.length;c++)o+=i[c];let a=this.geometry.morphTargetsRelative?1:1-o,l=s*e;return r[l]=a,r.set(i,l+1),this}updateMorphTargets(){}dispose(){super.dispose(),this.instanceMatrix.dispose(),this.instanceColor!==null&&this.instanceColor.dispose(),this.morphTexture!==null&&(this.morphTexture.dispose(),this.morphTexture=null)}},zs=new Ti,U0=new ce(.5,.5),Na=new M,us=class{constructor(e=new fn,t=new fn,i=new fn,s=new fn,r=new fn,o=new fn){this.planes=[e,t,i,s,r,o]}set(e,t,i,s,r,o){let a=this.planes;return a[0].copy(e),a[1].copy(t),a[2].copy(i),a[3].copy(s),a[4].copy(r),a[5].copy(o),this}copy(e){let t=this.planes;for(let i=0;i<6;i++)t[i].copy(e.planes[i]);return this}setFromProjectionMatrix(e,t=ai,i=!1){let s=this.planes,r=e.elements,o=r[0],a=r[1],l=r[2],c=r[3],h=r[4],d=r[5],u=r[6],f=r[7],p=r[8],v=r[9],g=r[10],m=r[11],_=r[12],T=r[13],y=r[14],A=r[15];if(s[0].setComponents(c-o,f-h,m-p,A-_).normalize(),s[1].setComponents(c+o,f+h,m+p,A+_).normalize(),s[2].setComponents(c+a,f+d,m+v,A+T).normalize(),s[3].setComponents(c-a,f-d,m-v,A-T).normalize(),i)s[4].setComponents(l,u,g,y).normalize(),s[5].setComponents(c-l,f-u,m-g,A-y).normalize();else if(s[4].setComponents(c-l,f-u,m-g,A-y).normalize(),t===ai)s[5].setComponents(c+l,f+u,m+g,A+y).normalize();else if(t===br)s[5].setComponents(l,u,g,y).normalize();else throw new Error("THREE.Frustum.setFromProjectionMatrix(): Invalid coordinate system: "+t);return this}intersectsObject(e){if(e.boundingSphere!==void 0)e.boundingSphere===null&&e.computeBoundingSphere(),zs.copy(e.boundingSphere).applyMatrix4(e.matrixWorld);else{let t=e.geometry;t.boundingSphere===null&&t.computeBoundingSphere(),zs.copy(t.boundingSphere).applyMatrix4(e.matrixWorld)}return this.intersectsSphere(zs)}intersectsSprite(e){zs.center.set(0,0,0);let t=U0.distanceTo(e.center);return zs.radius=.7071067811865476+t,zs.applyMatrix4(e.matrixWorld),this.intersectsSphere(zs)}intersectsSphere(e){let t=this.planes,i=e.center,s=-e.radius;for(let r=0;r<6;r++)if(t[r].distanceToPoint(i)<s)return!1;return!0}intersectsBox(e){let t=this.planes;for(let i=0;i<6;i++){let s=t[i];if(Na.x=s.normal.x>0?e.max.x:e.min.x,Na.y=s.normal.y>0?e.max.y:e.min.y,Na.z=s.normal.z>0?e.max.z:e.min.z,s.distanceToPoint(Na)<0)return!1}return!0}containsPoint(e){let t=this.planes;for(let i=0;i<6;i++)if(t[i].distanceToPoint(e)<0)return!1;return!0}clone(){return new this.constructor().copy(this)}},zd=new Ce,tl=class n{constructor(){this.coordinateSystem=ai,this._frustums=[],this._count=0}setFromArrayCamera(e){let t=e.cameras,i=this._frustums;for(let s=0;s<t.length;s++){let r=t[s];zd.multiplyMatrices(r.projectionMatrix,r.matrixWorldInverse),i[s]===void 0&&(i[s]=new us),i[s].setFromProjectionMatrix(zd,r.coordinateSystem,r.reversedDepth)}return this._count=t.length,this}getFrustum(e){return this._frustums[e]}intersectsObject(e){let t=this._frustums;for(let i=0;i<this._count;i++)if(t[i].intersectsObject(e))return!0;return!1}intersectsSprite(e){let t=this._frustums;for(let i=0;i<this._count;i++)if(t[i].intersectsSprite(e))return!0;return!1}intersectsSphere(e){let t=this._frustums;for(let i=0;i<this._count;i++)if(t[i].intersectsSphere(e))return!0;return!1}intersectsBox(e){let t=this._frustums;for(let i=0;i<this._count;i++)if(t[i].intersectsBox(e))return!0;return!1}containsPoint(e){let t=this._frustums;for(let i=0;i<this._count;i++)if(t[i].containsPoint(e))return!0;return!1}copy(e){this.coordinateSystem=e.coordinateSystem;let t=this._frustums,i=e._frustums;for(let s=0;s<e._count;s++)t[s]===void 0&&(t[s]=new us),t[s].copy(i[s]);return this._count=e._count,this}clone(){return new n().copy(this)}};var ds=class extends Ai{constructor(e){super(),this.isLineBasicMaterial=!0,this.type="LineBasicMaterial",this.color=new Ne(16777215),this.map=null,this.linewidth=1,this.linecap="round",this.linejoin="round",this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.linewidth=e.linewidth,this.linecap=e.linecap,this.linejoin=e.linejoin,this.fog=e.fog,this}},nl=new M,il=new M,Hd=new Ce,lo=new Vs,Da=new Ti,vh=new M,Vd=new M,Ar=class extends Kt{constructor(e=new ut,t=new ds){super(),this.isLine=!0,this.type="Line",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),e.morphTargetInfluences!==void 0?this.morphTargetInfluences=e.morphTargetInfluences.slice():this.morphTargetInfluences=void 0,e.morphTargetDictionary!==void 0?this.morphTargetDictionary=Object.assign({},e.morphTargetDictionary):this.morphTargetDictionary=void 0,this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}computeLineDistances(){let e=this.geometry;if(e.index===null){let t=e.attributes.position,i=[0];for(let s=1,r=t.count;s<r;s++)nl.fromBufferAttribute(t,s-1),il.fromBufferAttribute(t,s),i[s]=i[s-1],i[s]+=nl.distanceTo(il);e.setAttribute("lineDistance",new ze(i,1))}else qe("Line.computeLineDistances(): Computation only possible with non-indexed BufferGeometry.");return this}intersectsFrustum(e){return e.intersectsObject(this)}raycast(e,t){let i=this.geometry,s=this.matrixWorld,r=e.params.Line.threshold,o=i.drawRange;if(i.boundingSphere===null&&i.computeBoundingSphere(),Da.copy(i.boundingSphere),Da.applyMatrix4(s),Da.radius+=r,e.ray.intersectsSphere(Da)===!1)return;Hd.copy(s).invert(),lo.copy(e.ray).applyMatrix4(Hd);let a=r/((this.scale.x+this.scale.y+this.scale.z)/3),l=a*a,c=this.isLineSegments?2:1,h=i.index,u=i.attributes.position;if(h!==null){let f=Math.max(0,o.start),p=Math.min(h.count,o.start+o.count);for(let v=f,g=p-1;v<g;v+=c){let m=h.getX(v),_=h.getX(v+1),T=Fa(this,e,lo,l,m,_,v);T&&t.push(T)}if(this.isLineLoop){let v=h.getX(p-1),g=h.getX(f),m=Fa(this,e,lo,l,v,g,p-1);m&&t.push(m)}}else{let f=Math.max(0,o.start),p=Math.min(u.count,o.start+o.count);for(let v=f,g=p-1;v<g;v+=c){let m=Fa(this,e,lo,l,v,v+1,v);m&&t.push(m)}if(this.isLineLoop){let v=Fa(this,e,lo,l,p-1,f,p-1);v&&t.push(v)}}}updateMorphTargets(){let t=this.geometry.morphAttributes,i=Object.keys(t);if(i.length>0){let s=t[i[0]];if(s!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let r=0,o=s.length;r<o;r++){let a=s[r].name||String(r);this.morphTargetInfluences.push(0),this.morphTargetDictionary[a]=r}}}}};function Fa(n,e,t,i,s,r,o){let a=n.geometry.attributes.position;if(nl.fromBufferAttribute(a,s),il.fromBufferAttribute(a,r),t.distanceSqToSegment(nl,il,vh,Vd)>i)return;vh.applyMatrix4(n.matrixWorld);let c=e.ray.origin.distanceTo(vh);if(!(c<e.near||c>e.far))return{distance:c,point:Vd.clone().applyMatrix4(n.matrixWorld),index:o,face:null,faceIndex:null,barycoord:null,object:n}}var Gd=new M,Wd=new M,Mo=class extends Ar{constructor(e,t){super(e,t),this.isLineSegments=!0,this.type="LineSegments"}computeLineDistances(){let e=this.geometry;if(e.index===null){let t=e.attributes.position,i=[];for(let s=0,r=t.count;s<r;s+=2)Gd.fromBufferAttribute(t,s),Wd.fromBufferAttribute(t,s+1),i[s]=s===0?0:i[s-1],i[s+1]=i[s]+Gd.distanceTo(Wd);e.setAttribute("lineDistance",new ze(i,1))}else qe("LineSegments.computeLineDistances(): Computation only possible with non-indexed BufferGeometry.");return this}};var sl=class extends Ai{constructor(e){super(),this.isPointsMaterial=!0,this.type="PointsMaterial",this.color=new Ne(16777215),this.map=null,this.alphaMap=null,this.size=1,this.sizeAttenuation=!0,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.alphaMap=e.alphaMap,this.size=e.size,this.sizeAttenuation=e.sizeAttenuation,this.fog=e.fog,this}},Xd=new Ce,Ah=new Vs,Ua=new Ti,Oa=new M,bo=class extends Kt{constructor(e=new ut,t=new sl){super(),this.isPoints=!0,this.type="Points",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),e.morphTargetInfluences!==void 0?this.morphTargetInfluences=e.morphTargetInfluences.slice():this.morphTargetInfluences=void 0,e.morphTargetDictionary!==void 0?this.morphTargetDictionary=Object.assign({},e.morphTargetDictionary):this.morphTargetDictionary=void 0,this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}intersectsFrustum(e){return e.intersectsObject(this)}raycast(e,t){let i=this.geometry,s=this.matrixWorld,r=e.params.Points.threshold,o=i.drawRange;if(i.boundingSphere===null&&i.computeBoundingSphere(),Ua.copy(i.boundingSphere),Ua.applyMatrix4(s),Ua.radius+=r,e.ray.intersectsSphere(Ua)===!1)return;Xd.copy(s).invert(),Ah.copy(e.ray).applyMatrix4(Xd);let a=r/((this.scale.x+this.scale.y+this.scale.z)/3),l=a*a,c=i.index,d=i.attributes.position;if(c!==null){let u=Math.max(0,o.start),f=Math.min(c.count,o.start+o.count);for(let p=u,v=f;p<v;p++){let g=c.getX(p);Oa.fromBufferAttribute(d,g),qd(Oa,g,l,s,e,t,this)}}else{let u=Math.max(0,o.start),f=Math.min(d.count,o.start+o.count);for(let p=u,v=f;p<v;p++)Oa.fromBufferAttribute(d,p),qd(Oa,p,l,s,e,t,this)}}updateMorphTargets(){let t=this.geometry.morphAttributes,i=Object.keys(t);if(i.length>0){let s=t[i[0]];if(s!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let r=0,o=s.length;r<o;r++){let a=s[r].name||String(r);this.morphTargetInfluences.push(0),this.morphTargetDictionary[a]=r}}}}};function qd(n,e,t,i,s,r,o){let a=Ah.distanceSqToPoint(n);if(a<t){let l=new M;Ah.closestPointToPoint(n,l),l.applyMatrix4(i);let c=s.ray.origin.distanceTo(l);if(c<s.near||c>s.far)return;r.push({distance:c,distanceToRay:Math.sqrt(a),point:l,index:e,face:null,faceIndex:null,barycoord:null,object:o})}}var So=class extends Ln{constructor(e=[],t=Qs,i,s,r,o,a,l,c,h){super(e,t,i,s,r,o,a,l,c,h),this.isCubeTexture=!0,this.flipY=!1}get images(){return this.image}set images(e){this.image=e}},Yn=class extends Ln{constructor(e,t,i,s,r,o,a,l,c){super(e,t,i,s,r,o,a,l,c),this.isCanvasTexture=!0,this.needsUpdate=!0}};var Wi=class extends Ln{constructor(e,t,i=xi,s,r,o,a=jt,l=jt,c,h=Vi,d=1){if(h!==Vi&&h!==Zi)throw new Error("THREE.DepthTexture: format must be either THREE.DepthFormat or THREE.DepthStencilFormat");let u={width:e,height:t,depth:d};super(u,s,r,o,a,l,h,i,c),this.isDepthTexture=!0,this.flipY=!1,this.generateMipmaps=!1,this.compareFunction=null}copy(e){return super.copy(e),this.source=new Er(Object.assign({},e.image)),this.compareFunction=e.compareFunction,this}toJSON(e){let t=super.toJSON(e);return t.compareFunction=this.compareFunction,t}},Eo=class extends Wi{constructor(e,t=xi,i=Qs,s,r,o=jt,a=jt,l,c=Vi){let h={width:e,height:e,depth:1},d=[h,h,h,h,h,h];super(e,e,t,i,s,r,o,a,l,c),this.image=d,this.isCubeDepthTexture=!0,this.isCubeTexture=!0}get images(){return this.image}set images(e){this.image=e}},wo=class extends Ln{constructor(e=null){super(),this.sourceTexture=e,this.isExternalTexture=!0}copy(e){return super.copy(e),this.sourceTexture=e.sourceTexture,this}},Jn=class n extends ut{constructor(e=1,t=1,i=1,s=1,r=1,o=1){super(),this.type="BoxGeometry",this.parameters={width:e,height:t,depth:i,widthSegments:s,heightSegments:r,depthSegments:o};let a=this;s=Math.floor(s),r=Math.floor(r),o=Math.floor(o);let l=[],c=[],h=[],d=[],u=0,f=0;p("z","y","x",-1,-1,i,t,e,o,r,0),p("z","y","x",1,-1,i,t,-e,o,r,1),p("x","z","y",1,1,e,i,t,s,o,2),p("x","z","y",1,-1,e,i,-t,s,o,3),p("x","y","z",1,-1,e,t,i,s,r,4),p("x","y","z",-1,-1,e,t,-i,s,r,5),this.setIndex(l),this.setAttribute("position",new ze(c,3)),this.setAttribute("normal",new ze(h,3)),this.setAttribute("uv",new ze(d,2));function p(v,g,m,_,T,y,A,w,x,b,L){let P=y/x,U=A/b,k=y/2,W=A/2,I=w/2,X=x+1,J=b+1,q=0,re=0,Z=new M;for(let ne=0;ne<J;ne++){let oe=ne*U-W;for(let Le=0;Le<X;Le++){let Ge=Le*P-k;Z[v]=Ge*_,Z[g]=oe*T,Z[m]=I,c.push(Z.x,Z.y,Z.z),Z[v]=0,Z[g]=0,Z[m]=w>0?1:-1,h.push(Z.x,Z.y,Z.z),d.push(Le/x),d.push(1-ne/b),q+=1}}for(let ne=0;ne<b;ne++)for(let oe=0;oe<x;oe++){let Le=u+oe+X*ne,Ge=u+oe+X*(ne+1),Q=u+(oe+1)+X*(ne+1),we=u+(oe+1)+X*ne;l.push(Le,Ge,we),l.push(Ge,Q,we),re+=6}a.addGroup(f,re,L),f+=re,u+=q}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.width,e.height,e.depth,e.widthSegments,e.heightSegments,e.depthSegments)}};var Xs=class n extends ut{constructor(e=1,t=32,i=0,s=Math.PI*2){super(),this.type="CircleGeometry",this.parameters={radius:e,segments:t,thetaStart:i,thetaLength:s},t=Math.max(3,t);let r=[],o=[],a=[],l=[],c=new M,h=new ce;o.push(0,0,0),a.push(0,0,1),l.push(.5,.5);for(let d=0,u=3;d<=t;d++,u+=3){let f=i+d/t*s;c.x=e*Math.cos(f),c.y=e*Math.sin(f),o.push(c.x,c.y,c.z),a.push(0,0,1),h.x=(o[u]/e+1)/2,h.y=(o[u+1]/e+1)/2,l.push(h.x,h.y)}for(let d=1;d<=t;d++)r.push(d,d+1,0);this.setIndex(r),this.setAttribute("position",new ze(o,3)),this.setAttribute("normal",new ze(a,3)),this.setAttribute("uv",new ze(l,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.radius,e.segments,e.thetaStart,e.thetaLength)}},bt=class n extends ut{constructor(e=1,t=1,i=1,s=32,r=1,o=!1,a=0,l=Math.PI*2){super(),this.type="CylinderGeometry",this.parameters={radiusTop:e,radiusBottom:t,height:i,radialSegments:s,heightSegments:r,openEnded:o,thetaStart:a,thetaLength:l};let c=this;s=Math.floor(s),r=Math.floor(r);let h=[],d=[],u=[],f=[],p=0,v=[],g=i/2,m=0;_(),o===!1&&(e>0&&T(!0),t>0&&T(!1)),this.setIndex(h),this.setAttribute("position",new ze(d,3)),this.setAttribute("normal",new ze(u,3)),this.setAttribute("uv",new ze(f,2));function _(){let y=new M,A=new M,w=0,x=(t-e)/i;for(let b=0;b<=r;b++){let L=[],P=b/r,U=P*(t-e)+e;for(let k=0;k<=s;k++){let W=k/s,I=W*l+a,X=Math.sin(I),J=Math.cos(I);A.x=U*X,A.y=-P*i+g,A.z=U*J,d.push(A.x,A.y,A.z),y.set(X,x,J).normalize(),u.push(y.x,y.y,y.z),f.push(W,1-P),L.push(p++)}v.push(L)}for(let b=0;b<s;b++)for(let L=0;L<r;L++){let P=v[L][b],U=v[L+1][b],k=v[L+1][b+1],W=v[L][b+1];(e>0||L!==0)&&(h.push(P,U,W),w+=3),(t>0||L!==r-1)&&(h.push(U,k,W),w+=3)}c.addGroup(m,w,0),m+=w}function T(y){let A=p,w=new ce,x=new M,b=0,L=y===!0?e:t,P=y===!0?1:-1;for(let k=1;k<=s;k++)d.push(0,g*P,0),u.push(0,P,0),f.push(.5,.5),p++;let U=p;for(let k=0;k<=s;k++){let I=k/s*l+a,X=Math.cos(I),J=Math.sin(I);x.x=L*J,x.y=g*P,x.z=L*X,d.push(x.x,x.y,x.z),u.push(0,P,0),w.x=X*.5+.5,w.y=J*.5*P+.5,f.push(w.x,w.y),p++}for(let k=0;k<s;k++){let W=A+k,I=U+k;y===!0?h.push(I,I+1,W):h.push(I+1,I,W),b+=3}c.addGroup(m,b,y===!0?1:2),m+=b}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.radiusTop,e.radiusBottom,e.height,e.radialSegments,e.heightSegments,e.openEnded,e.thetaStart,e.thetaLength)}};var Rr=class n extends ut{constructor(e=[],t=[],i=1,s=0){super(),this.type="PolyhedronGeometry",this.parameters={vertices:e,indices:t,radius:i,detail:s};let r=[],o=[];a(s),c(i),h(),this.setAttribute("position",new ze(r,3)),this.setAttribute("normal",new ze(r.slice(),3)),this.setAttribute("uv",new ze(o,2)),s===0?this.computeVertexNormals():this.normalizeNormals();function a(_){let T=new M,y=new M,A=new M;for(let w=0;w<t.length;w+=3)f(t[w+0],T),f(t[w+1],y),f(t[w+2],A),l(T,y,A,_)}function l(_,T,y,A){let w=A+1,x=[];for(let b=0;b<=w;b++){x[b]=[];let L=_.clone().lerp(y,b/w),P=T.clone().lerp(y,b/w),U=w-b;for(let k=0;k<=U;k++)k===0&&b===w?x[b][k]=L:x[b][k]=L.clone().lerp(P,k/U)}for(let b=0;b<w;b++)for(let L=0;L<2*(w-b)-1;L++){let P=Math.floor(L/2);L%2===0?(u(x[b][P+1]),u(x[b+1][P]),u(x[b][P])):(u(x[b][P+1]),u(x[b+1][P+1]),u(x[b+1][P]))}}function c(_){let T=new M;for(let y=0;y<r.length;y+=3)T.x=r[y+0],T.y=r[y+1],T.z=r[y+2],T.normalize().multiplyScalar(_),r[y+0]=T.x,r[y+1]=T.y,r[y+2]=T.z}function h(){let _=new M;for(let T=0;T<r.length;T+=3){_.x=r[T+0],_.y=r[T+1],_.z=r[T+2];let y=g(_)/2/Math.PI+.5,A=m(_)/Math.PI+.5;o.push(y,1-A)}p(),d()}function d(){for(let _=0;_<o.length;_+=6){let T=o[_+0],y=o[_+2],A=o[_+4],w=Math.max(T,y,A),x=Math.min(T,y,A);w>.9&&x<.1&&(T<.2&&(o[_+0]+=1),y<.2&&(o[_+2]+=1),A<.2&&(o[_+4]+=1))}}function u(_){r.push(_.x,_.y,_.z)}function f(_,T){let y=_*3;T.x=e[y+0],T.y=e[y+1],T.z=e[y+2]}function p(){let _=new M,T=new M,y=new M,A=new M,w=new ce,x=new ce,b=new ce;for(let L=0,P=0;L<r.length;L+=9,P+=6){_.set(r[L+0],r[L+1],r[L+2]),T.set(r[L+3],r[L+4],r[L+5]),y.set(r[L+6],r[L+7],r[L+8]),w.set(o[P+0],o[P+1]),x.set(o[P+2],o[P+3]),b.set(o[P+4],o[P+5]),A.copy(_).add(T).add(y).divideScalar(3);let U=g(A);v(w,P+0,_,U),v(x,P+2,T,U),v(b,P+4,y,U)}}function v(_,T,y,A){A<0&&_.x===1&&(o[T]=_.x-1),y.x===0&&y.z===0&&(o[T]=A/2/Math.PI+.5)}function g(_){return Math.atan2(_.z,-_.x)}function m(_){return Math.atan2(-_.y,Math.sqrt(_.x*_.x+_.z*_.z))}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.vertices,e.indices,e.radius,e.detail)}},To=class n extends Rr{constructor(e=1,t=0){let i=(1+Math.sqrt(5))/2,s=1/i,r=[-1,-1,-1,-1,-1,1,-1,1,-1,-1,1,1,1,-1,-1,1,-1,1,1,1,-1,1,1,1,0,-s,-i,0,-s,i,0,s,-i,0,s,i,-s,-i,0,-s,i,0,s,-i,0,s,i,0,-i,0,-s,i,0,-s,-i,0,s,i,0,s],o=[3,11,7,3,7,15,3,15,13,7,19,17,7,17,6,7,6,15,17,4,8,17,8,10,17,10,6,8,0,16,8,16,2,8,2,10,0,12,1,0,1,18,0,18,16,6,10,2,6,2,13,6,13,15,2,16,18,2,18,3,2,3,13,18,1,9,18,9,11,18,11,3,4,14,12,4,12,0,4,0,8,11,9,5,11,5,19,11,19,7,19,5,14,19,14,4,19,4,17,1,12,14,1,14,5,1,5,9];super(r,o,e,t),this.type="DodecahedronGeometry",this.parameters={radius:e,detail:t}}static fromJSON(e){return new n(e.radius,e.detail)}};var li=class{constructor(){this.type="Curve",this.arcLengthDivisions=200,this.needsUpdate=!1,this.cacheArcLengths=null}getPoint(){qe("Curve: .getPoint() not implemented.")}getPointAt(e,t){let i=this.getUtoTmapping(e);return this.getPoint(i,t)}getPoints(e=5){let t=[];for(let i=0;i<=e;i++)t.push(this.getPoint(i/e));return t}getSpacedPoints(e=5){let t=[];for(let i=0;i<=e;i++)t.push(this.getPointAt(i/e));return t}getLength(){let e=this.getLengths();return e[e.length-1]}getLengths(e=this.arcLengthDivisions){if(this.cacheArcLengths&&this.cacheArcLengths.length===e+1&&!this.needsUpdate)return this.cacheArcLengths;this.needsUpdate=!1;let t=[],i,s=this.getPoint(0),r=0;t.push(0);for(let o=1;o<=e;o++)i=this.getPoint(o/e),r+=i.distanceTo(s),t.push(r),s=i;return this.cacheArcLengths=t,t}updateArcLengths(){this.needsUpdate=!0,this.getLengths()}getUtoTmapping(e,t=null){let i=this.getLengths(),s=0,r=i.length,o;t?o=t:o=e*i[r-1];let a=0,l=r-1,c;for(;a<=l;)if(s=Math.floor(a+(l-a)/2),c=i[s]-o,c<0)a=s+1;else if(c>0)l=s-1;else{l=s;break}if(s=l,i[s]===o)return s/(r-1);let h=i[s],u=i[s+1]-h,f=(o-h)/u;return(s+f)/(r-1)}getTangent(e,t){let s=e-1e-4,r=e+1e-4;s<0&&(s=0),r>1&&(r=1);let o=this.getPoint(s),a=this.getPoint(r),l=t||(o.isVector2?new ce:new M);return l.copy(a).sub(o).normalize(),l}getTangentAt(e,t){let i=this.getUtoTmapping(e);return this.getTangent(i,t)}computeFrenetFrames(e,t=!1){let i=new M,s=[],r=[],o=[],a=new M,l=new Ce;for(let f=0;f<=e;f++){let p=f/e;s[f]=this.getTangentAt(p,new M)}r[0]=new M,o[0]=new M;let c=Number.MAX_VALUE,h=Math.abs(s[0].x),d=Math.abs(s[0].y),u=Math.abs(s[0].z);h<=c&&(c=h,i.set(1,0,0)),d<=c&&(c=d,i.set(0,1,0)),u<=c&&i.set(0,0,1),a.crossVectors(s[0],i).normalize(),r[0].crossVectors(s[0],a),o[0].crossVectors(s[0],r[0]);for(let f=1;f<=e;f++){if(r[f]=r[f-1].clone(),o[f]=o[f-1].clone(),a.crossVectors(s[f-1],s[f]),a.length()>Number.EPSILON){a.normalize();let p=Math.acos(lt(s[f-1].dot(s[f]),-1,1));r[f].applyMatrix4(l.makeRotationAxis(a,p))}o[f].crossVectors(s[f],r[f])}if(t===!0){let f=Math.acos(lt(r[0].dot(r[e]),-1,1));f/=e,s[0].dot(a.crossVectors(r[0],r[e]))>0&&(f=-f);for(let p=1;p<=e;p++)r[p].applyMatrix4(l.makeRotationAxis(s[p],f*p)),o[p].crossVectors(s[p],r[p])}return{tangents:s,normals:r,binormals:o}}clone(){return new this.constructor().copy(this)}copy(e){return this.arcLengthDivisions=e.arcLengthDivisions,this.cacheArcLengths=null,this}toJSON(){let e={metadata:{version:4.7,type:"Curve",generator:"Curve.toJSON"}};return e.arcLengthDivisions=this.arcLengthDivisions,e.type=this.type,e}fromJSON(e){return this.arcLengthDivisions=e.arcLengthDivisions,this.cacheArcLengths=null,this}},Ao=class extends li{constructor(e=0,t=0,i=1,s=1,r=0,o=Math.PI*2,a=!1,l=0){super(),this.isEllipseCurve=!0,this.type="EllipseCurve",this.aX=e,this.aY=t,this.xRadius=i,this.yRadius=s,this.aStartAngle=r,this.aEndAngle=o,this.aClockwise=a,this.aRotation=l}getPoint(e,t=new ce){let i=t,s=Math.PI*2,r=this.aEndAngle-this.aStartAngle,o=Math.abs(r)<Number.EPSILON;for(;r<0;)r+=s;for(;r>s;)r-=s;r<Number.EPSILON&&(o?r=0:r=s),this.aClockwise===!0&&!o&&(r===s?r=-s:r=r-s);let a=this.aStartAngle+e*r,l=this.aX+this.xRadius*Math.cos(a),c=this.aY+this.yRadius*Math.sin(a);if(this.aRotation!==0){let h=Math.cos(this.aRotation),d=Math.sin(this.aRotation),u=l-this.aX,f=c-this.aY;l=u*h-f*d+this.aX,c=u*d+f*h+this.aY}return i.set(l,c)}copy(e){return super.copy(e),this.aX=e.aX,this.aY=e.aY,this.xRadius=e.xRadius,this.yRadius=e.yRadius,this.aStartAngle=e.aStartAngle,this.aEndAngle=e.aEndAngle,this.aClockwise=e.aClockwise,this.aRotation=e.aRotation,this}toJSON(){let e=super.toJSON();return e.aX=this.aX,e.aY=this.aY,e.xRadius=this.xRadius,e.yRadius=this.yRadius,e.aStartAngle=this.aStartAngle,e.aEndAngle=this.aEndAngle,e.aClockwise=this.aClockwise,e.aRotation=this.aRotation,e}fromJSON(e){return super.fromJSON(e),this.aX=e.aX,this.aY=e.aY,this.xRadius=e.xRadius,this.yRadius=e.yRadius,this.aStartAngle=e.aStartAngle,this.aEndAngle=e.aEndAngle,this.aClockwise=e.aClockwise,this.aRotation=e.aRotation,this}},rl=class extends Ao{constructor(e,t,i,s,r,o){super(e,t,i,i,s,r,o),this.isArcCurve=!0,this.type="ArcCurve"}};function eu(){let n=0,e=0,t=0,i=0;function s(r,o,a,l){n=r,e=a,t=-3*r+3*o-2*a-l,i=2*r-2*o+a+l}return{initCatmullRom:function(r,o,a,l,c){s(o,a,c*(a-r),c*(l-o))},initNonuniformCatmullRom:function(r,o,a,l,c,h,d){let u=(o-r)/c-(a-r)/(c+h)+(a-o)/h,f=(a-o)/h-(l-o)/(h+d)+(l-a)/d;u*=h,f*=h,s(o,a,u,f)},calc:function(r){let o=r*r,a=o*r;return n+e*r+t*o+i*a}}}var Yd=new M,Jd=new M,_h=new eu,yh=new eu,Mh=new eu,Xi=class extends li{constructor(e=[],t=!1,i="centripetal",s=.5){super(),this.isCatmullRomCurve3=!0,this.type="CatmullRomCurve3",this.points=e,this.closed=t,this.curveType=i,this.tension=s}getPoint(e,t=new M){let i=t,s=this.points,r=s.length,o=(r-(this.closed?0:1))*e,a=Math.floor(o),l=o-a;this.closed?a+=a>0?0:(Math.floor(Math.abs(a)/r)+1)*r:l===0&&a===r-1&&(a=r-2,l=1);let c,h;this.closed||a>0?c=s[(a-1)%r]:(Jd.subVectors(s[0],s[1]).add(s[0]),c=Jd);let d=s[a%r],u=s[(a+1)%r];if(this.closed||a+2<r?h=s[(a+2)%r]:(Yd.subVectors(s[r-1],s[r-2]).add(s[r-1]),h=Yd),this.curveType==="centripetal"||this.curveType==="chordal"){let f=this.curveType==="chordal"?.5:.25,p=Math.pow(c.distanceToSquared(d),f),v=Math.pow(d.distanceToSquared(u),f),g=Math.pow(u.distanceToSquared(h),f);v<1e-4&&(v=1),p<1e-4&&(p=v),g<1e-4&&(g=v),_h.initNonuniformCatmullRom(c.x,d.x,u.x,h.x,p,v,g),yh.initNonuniformCatmullRom(c.y,d.y,u.y,h.y,p,v,g),Mh.initNonuniformCatmullRom(c.z,d.z,u.z,h.z,p,v,g)}else this.curveType==="catmullrom"&&(_h.initCatmullRom(c.x,d.x,u.x,h.x,this.tension),yh.initCatmullRom(c.y,d.y,u.y,h.y,this.tension),Mh.initCatmullRom(c.z,d.z,u.z,h.z,this.tension));return i.set(_h.calc(l),yh.calc(l),Mh.calc(l)),i}copy(e){super.copy(e),this.points=[];for(let t=0,i=e.points.length;t<i;t++){let s=e.points[t];this.points.push(s.clone())}return this.closed=e.closed,this.curveType=e.curveType,this.tension=e.tension,this}toJSON(){let e=super.toJSON();e.points=[];for(let t=0,i=this.points.length;t<i;t++){let s=this.points[t];e.points.push(s.toArray())}return e.closed=this.closed,e.curveType=this.curveType,e.tension=this.tension,e}fromJSON(e){super.fromJSON(e),this.points=[];for(let t=0,i=e.points.length;t<i;t++){let s=e.points[t];this.points.push(new M().fromArray(s))}return this.closed=e.closed,this.curveType=e.curveType,this.tension=e.tension,this}};function $d(n,e,t,i,s){let r=(i-e)*.5,o=(s-t)*.5,a=n*n,l=n*a;return(2*t-2*i+r+o)*l+(-3*t+3*i-2*r-o)*a+r*n+t}function O0(n,e){let t=1-n;return t*t*e}function B0(n,e){return 2*(1-n)*n*e}function k0(n,e){return n*n*e}function co(n,e,t,i){return O0(n,e)+B0(n,t)+k0(n,i)}function z0(n,e){let t=1-n;return t*t*t*e}function H0(n,e){let t=1-n;return 3*t*t*n*e}function V0(n,e){return 3*(1-n)*n*n*e}function G0(n,e){return n*n*n*e}function ho(n,e,t,i,s){return z0(n,e)+H0(n,t)+V0(n,i)+G0(n,s)}var ol=class extends li{constructor(e=new ce,t=new ce,i=new ce,s=new ce){super(),this.isCubicBezierCurve=!0,this.type="CubicBezierCurve",this.v0=e,this.v1=t,this.v2=i,this.v3=s}getPoint(e,t=new ce){let i=t,s=this.v0,r=this.v1,o=this.v2,a=this.v3;return i.set(ho(e,s.x,r.x,o.x,a.x),ho(e,s.y,r.y,o.y,a.y)),i}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this.v3.copy(e.v3),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e.v3=this.v3.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this.v3.fromArray(e.v3),this}},al=class extends li{constructor(e=new M,t=new M,i=new M,s=new M){super(),this.isCubicBezierCurve3=!0,this.type="CubicBezierCurve3",this.v0=e,this.v1=t,this.v2=i,this.v3=s}getPoint(e,t=new M){let i=t,s=this.v0,r=this.v1,o=this.v2,a=this.v3;return i.set(ho(e,s.x,r.x,o.x,a.x),ho(e,s.y,r.y,o.y,a.y),ho(e,s.z,r.z,o.z,a.z)),i}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this.v3.copy(e.v3),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e.v3=this.v3.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this.v3.fromArray(e.v3),this}},ll=class extends li{constructor(e=new ce,t=new ce){super(),this.isLineCurve=!0,this.type="LineCurve",this.v1=e,this.v2=t}getPoint(e,t=new ce){let i=t;return e===1?i.copy(this.v2):(i.copy(this.v2).sub(this.v1),i.multiplyScalar(e).add(this.v1)),i}getPointAt(e,t){return this.getPoint(e,t)}getTangent(e,t=new ce){return t.subVectors(this.v2,this.v1).normalize()}getTangentAt(e,t){return this.getTangent(e,t)}copy(e){return super.copy(e),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},cl=class extends li{constructor(e=new M,t=new M){super(),this.isLineCurve3=!0,this.type="LineCurve3",this.v1=e,this.v2=t}getPoint(e,t=new M){let i=t;return e===1?i.copy(this.v2):(i.copy(this.v2).sub(this.v1),i.multiplyScalar(e).add(this.v1)),i}getPointAt(e,t){return this.getPoint(e,t)}getTangent(e,t=new M){return t.subVectors(this.v2,this.v1).normalize()}getTangentAt(e,t){return this.getTangent(e,t)}copy(e){return super.copy(e),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},hl=class extends li{constructor(e=new ce,t=new ce,i=new ce){super(),this.isQuadraticBezierCurve=!0,this.type="QuadraticBezierCurve",this.v0=e,this.v1=t,this.v2=i}getPoint(e,t=new ce){let i=t,s=this.v0,r=this.v1,o=this.v2;return i.set(co(e,s.x,r.x,o.x),co(e,s.y,r.y,o.y)),i}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},Ro=class extends li{constructor(e=new M,t=new M,i=new M){super(),this.isQuadraticBezierCurve3=!0,this.type="QuadraticBezierCurve3",this.v0=e,this.v1=t,this.v2=i}getPoint(e,t=new M){let i=t,s=this.v0,r=this.v1,o=this.v2;return i.set(co(e,s.x,r.x,o.x),co(e,s.y,r.y,o.y),co(e,s.z,r.z,o.z)),i}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},ul=class extends li{constructor(e=[]){super(),this.isSplineCurve=!0,this.type="SplineCurve",this.points=e}getPoint(e,t=new ce){let i=t,s=this.points,r=(s.length-1)*e,o=Math.floor(r),a=r-o,l=s[o===0?o:o-1],c=s[o],h=s[o>s.length-2?s.length-1:o+1],d=s[o>s.length-3?s.length-1:o+2];return i.set($d(a,l.x,c.x,h.x,d.x),$d(a,l.y,c.y,h.y,d.y)),i}copy(e){super.copy(e),this.points=[];for(let t=0,i=e.points.length;t<i;t++){let s=e.points[t];this.points.push(s.clone())}return this}toJSON(){let e=super.toJSON();e.points=[];for(let t=0,i=this.points.length;t<i;t++){let s=this.points[t];e.points.push(s.toArray())}return e}fromJSON(e){super.fromJSON(e),this.points=[];for(let t=0,i=e.points.length;t<i;t++){let s=e.points[t];this.points.push(new ce().fromArray(s))}return this}},W0=Object.freeze({__proto__:null,ArcCurve:rl,CatmullRomCurve3:Xi,CubicBezierCurve:ol,CubicBezierCurve3:al,EllipseCurve:Ao,LineCurve:ll,LineCurve3:cl,QuadraticBezierCurve:hl,QuadraticBezierCurve3:Ro,SplineCurve:ul});var qs=class n extends Rr{constructor(e=1,t=0){let i=(1+Math.sqrt(5))/2,s=[-1,i,0,1,i,0,-1,-i,0,1,-i,0,0,-1,i,0,1,i,0,-1,-i,0,1,-i,i,0,-1,i,0,1,-i,0,-1,-i,0,1],r=[0,11,5,0,5,1,0,1,7,0,7,10,0,10,11,1,5,9,5,11,4,11,10,2,10,7,6,7,1,8,3,9,4,3,4,2,3,2,6,3,6,8,3,8,9,4,9,5,2,4,11,6,2,10,8,6,7,9,8,1];super(s,r,e,t),this.type="IcosahedronGeometry",this.parameters={radius:e,detail:t}}static fromJSON(e){return new n(e.radius,e.detail)}},Cr=class n extends ut{constructor(e=[new ce(0,-.5),new ce(.5,0),new ce(0,.5)],t=12,i=0,s=Math.PI*2){super(),this.type="LatheGeometry",this.parameters={points:e,segments:t,phiStart:i,phiLength:s},t=Math.floor(t),s=lt(s,0,Math.PI*2);let r=[],o=[],a=[],l=[],c=[],h=1/t,d=new M,u=new ce,f=new M,p=new M,v=new M,g=0,m=0;for(let _=0;_<=e.length-1;_++)switch(_){case 0:g=e[_+1].x-e[_].x,m=e[_+1].y-e[_].y,f.x=m*1,f.y=-g,f.z=m*0,v.copy(f),f.normalize(),l.push(f.x,f.y,f.z);break;case e.length-1:v.normalize(),l.push(v.x,v.y,v.z);break;default:g=e[_+1].x-e[_].x,m=e[_+1].y-e[_].y,f.x=m*1,f.y=-g,f.z=m*0,p.copy(f),f.x+=v.x,f.y+=v.y,f.z+=v.z,f.normalize(),l.push(f.x,f.y,f.z),v.copy(p)}for(let _=0;_<=t;_++){let T=i+_*h*s,y=Math.sin(T),A=Math.cos(T);for(let w=0;w<=e.length-1;w++){d.x=e[w].x*y,d.y=e[w].y,d.z=e[w].x*A,o.push(d.x,d.y,d.z),u.x=_/t,u.y=w/(e.length-1),a.push(u.x,u.y);let x=l[3*w+0]*y,b=l[3*w+1],L=l[3*w+0]*A;c.push(x,b,L)}}for(let _=0;_<t;_++)for(let T=0;T<e.length-1;T++){let y=T+_*e.length,A=y,w=y+e.length,x=y+e.length+1,b=y+1;r.push(A,w,b),r.push(x,b,w)}this.setIndex(r),this.setAttribute("position",new ze(o,3)),this.setAttribute("uv",new ze(a,2)),this.setAttribute("normal",new ze(c,3))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.points,e.segments,e.phiStart,e.phiLength)}},Co=class n extends Rr{constructor(e=1,t=0){let i=[1,0,0,-1,0,0,0,1,0,0,-1,0,0,0,1,0,0,-1],s=[0,2,4,0,4,3,0,3,5,0,5,2,1,2,5,1,5,3,1,3,4,1,4,2];super(i,s,e,t),this.type="OctahedronGeometry",this.parameters={radius:e,detail:t}}static fromJSON(e){return new n(e.radius,e.detail)}},Ri=class n extends ut{constructor(e=1,t=1,i=1,s=1){super(),this.type="PlaneGeometry",this.parameters={width:e,height:t,widthSegments:i,heightSegments:s};let r=e/2,o=t/2,a=Math.floor(i),l=Math.floor(s),c=a+1,h=l+1,d=e/a,u=t/l,f=[],p=[],v=[],g=[];for(let m=0;m<h;m++){let _=m*u-o;for(let T=0;T<c;T++){let y=T*d-r;p.push(y,-_,0),v.push(0,0,1),g.push(T/a),g.push(1-m/l)}}for(let m=0;m<l;m++)for(let _=0;_<a;_++){let T=_+c*m,y=_+c*(m+1),A=_+1+c*(m+1),w=_+1+c*m;f.push(T,y,w),f.push(y,A,w)}this.setIndex(f),this.setAttribute("position",new ze(p,3)),this.setAttribute("normal",new ze(v,3)),this.setAttribute("uv",new ze(g,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.width,e.height,e.widthSegments,e.heightSegments)}},Po=class n extends ut{constructor(e=.5,t=1,i=32,s=1,r=0,o=Math.PI*2){super(),this.type="RingGeometry",this.parameters={innerRadius:e,outerRadius:t,thetaSegments:i,phiSegments:s,thetaStart:r,thetaLength:o},i=Math.max(3,i),s=Math.max(1,s);let a=[],l=[],c=[],h=[],d=e,u=(t-e)/s,f=new M,p=new ce;for(let v=0;v<=s;v++){for(let g=0;g<=i;g++){let m=r+g/i*o;f.x=d*Math.cos(m),f.y=d*Math.sin(m),l.push(f.x,f.y,f.z),c.push(0,0,1),p.x=(f.x/t+1)/2,p.y=(f.y/t+1)/2,h.push(p.x,p.y)}d+=u}for(let v=0;v<s;v++){let g=v*(i+1);for(let m=0;m<i;m++){let _=m+g,T=_,y=_+i+1,A=_+i+2,w=_+1;a.push(T,y,w),a.push(y,A,w)}}this.setIndex(a),this.setAttribute("position",new ze(l,3)),this.setAttribute("normal",new ze(c,3)),this.setAttribute("uv",new ze(h,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.innerRadius,e.outerRadius,e.thetaSegments,e.phiSegments,e.thetaStart,e.thetaLength)}};var Ys=class n extends ut{constructor(e=1,t=32,i=16,s=0,r=Math.PI*2,o=0,a=Math.PI){super(),this.type="SphereGeometry",this.parameters={radius:e,widthSegments:t,heightSegments:i,phiStart:s,phiLength:r,thetaStart:o,thetaLength:a},t=Math.max(3,Math.floor(t)),i=Math.max(2,Math.floor(i));let l=Math.min(o+a,Math.PI),c=0,h=[],d=new M,u=new M,f=[],p=[],v=[],g=[];for(let m=0;m<=i;m++){let _=[],T=m/i,y=o+T*a,A=e*Math.cos(y),w=Math.sqrt(e*e-A*A),x=0;m===0&&o===0?x=.5/t:m===i&&l===Math.PI&&(x=-.5/t);for(let b=0;b<=t;b++){let L=b/t,P=s+L*r;d.x=-w*Math.cos(P),d.y=A,d.z=w*Math.sin(P),p.push(d.x,d.y,d.z),u.copy(d).normalize(),v.push(u.x,u.y,u.z),g.push(L+x,1-T),_.push(c++)}h.push(_)}for(let m=0;m<i;m++)for(let _=0;_<t;_++){let T=h[m][_+1],y=h[m][_],A=h[m+1][_],w=h[m+1][_+1];(m!==0||o>0)&&f.push(T,y,w),(m!==i-1||l<Math.PI)&&f.push(y,A,w)}this.setIndex(f),this.setAttribute("position",new ze(p,3)),this.setAttribute("normal",new ze(v,3)),this.setAttribute("uv",new ze(g,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.radius,e.widthSegments,e.heightSegments,e.phiStart,e.phiLength,e.thetaStart,e.thetaLength)}};var Ut=class n extends ut{constructor(e=1,t=.4,i=12,s=48,r=Math.PI*2,o=0,a=Math.PI*2){super(),this.type="TorusGeometry",this.parameters={radius:e,tube:t,radialSegments:i,tubularSegments:s,arc:r,thetaStart:o,thetaLength:a},i=Math.floor(i),s=Math.floor(s);let l=[],c=[],h=[],d=[],u=new M,f=new M,p=new M;for(let v=0;v<=i;v++){let g=o+v/i*a;for(let m=0;m<=s;m++){let _=m/s*r;f.x=(e+t*Math.cos(g))*Math.cos(_),f.y=(e+t*Math.cos(g))*Math.sin(_),f.z=t*Math.sin(g),c.push(f.x,f.y,f.z),u.x=e*Math.cos(_),u.y=e*Math.sin(_),p.subVectors(f,u).normalize(),h.push(p.x,p.y,p.z),d.push(m/s),d.push(v/i)}}for(let v=1;v<=i;v++)for(let g=1;g<=s;g++){let m=(s+1)*v+g-1,_=(s+1)*(v-1)+g-1,T=(s+1)*(v-1)+g,y=(s+1)*v+g;l.push(m,_,y),l.push(_,T,y)}this.setIndex(l),this.setAttribute("position",new ze(c,3)),this.setAttribute("normal",new ze(h,3)),this.setAttribute("uv",new ze(d,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new n(e.radius,e.tube,e.radialSegments,e.tubularSegments,e.arc,e.thetaStart,e.thetaLength)}};var fs=class n extends ut{constructor(e=new Ro(new M(-1,-1,0),new M(-1,1,0),new M(1,1,0)),t=64,i=1,s=8,r=!1){super(),this.type="TubeGeometry",this.parameters={path:e,tubularSegments:t,radius:i,radialSegments:s,closed:r};let o=e.computeFrenetFrames(t,r);this.tangents=o.tangents,this.normals=o.normals,this.binormals=o.binormals;let a=new M,l=new M,c=new ce,h=new M,d=[],u=[],f=[],p=[];v(),this.setIndex(p),this.setAttribute("position",new ze(d,3)),this.setAttribute("normal",new ze(u,3)),this.setAttribute("uv",new ze(f,2));function v(){for(let T=0;T<t;T++)g(T);g(r===!1?t:0),_(),m()}function g(T){h=e.getPointAt(T/t,h);let y=o.normals[T],A=o.binormals[T];for(let w=0;w<=s;w++){let x=w/s*Math.PI*2,b=Math.sin(x),L=-Math.cos(x);l.x=L*y.x+b*A.x,l.y=L*y.y+b*A.y,l.z=L*y.z+b*A.z,l.normalize(),u.push(l.x,l.y,l.z),a.x=h.x+i*l.x,a.y=h.y+i*l.y,a.z=h.z+i*l.z,d.push(a.x,a.y,a.z)}}function m(){for(let T=1;T<=t;T++)for(let y=1;y<=s;y++){let A=(s+1)*(T-1)+(y-1),w=(s+1)*T+(y-1),x=(s+1)*T+y,b=(s+1)*(T-1)+y;p.push(A,w,b),p.push(w,x,b)}}function _(){for(let T=0;T<=t;T++)for(let y=0;y<=s;y++)c.x=T/t,c.y=y/s,f.push(c.x,c.y)}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}toJSON(){let e=super.toJSON();return e.path=this.parameters.path.toJSON(),e}static fromJSON(e){return new n(new W0[e.path.type]().fromJSON(e.path),e.tubularSegments,e.radius,e.radialSegments,e.closed)}};function tr(n){let e={};for(let t in n){e[t]={};for(let i in n[t]){let s=n[t][i];if(Zd(s))s.isRenderTargetTexture?(qe("UniformsUtils: Textures of render targets cannot be cloned via cloneUniforms() or mergeUniforms()."),e[t][i]=null):e[t][i]=s.clone();else if(Array.isArray(s))if(Zd(s[0])){let r=[];for(let o=0,a=s.length;o<a;o++)r[o]=s[o].clone();e[t][i]=r}else e[t][i]=s.slice();else e[t][i]=s}}return e}function Tn(n){let e={};for(let t=0;t<n.length;t++){let i=tr(n[t]);for(let s in i)e[s]=i[s]}return e}function Zd(n){return n&&(n.isColor||n.isMatrix3||n.isMatrix4||n.isVector2||n.isVector3||n.isVector4||n.isTexture||n.isQuaternion)}function X0(n){let e=[];for(let t=0;t<n.length;t++)e.push(n[t].clone());return e}function tu(n){let e=n.getRenderTarget();return e===null?n.outputColorSpace:e.isXRRenderTarget===!0?e.texture.colorSpace:ht.workingColorSpace}var Ki={clone:tr,merge:Tn},q0=`void main() {
	gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
}`,Y0=`void main() {
	gl_FragColor = vec4( 1.0, 0.0, 0.0, 1.0 );
}`,It=class extends Ai{constructor(e){super(),this.isShaderMaterial=!0,this.type="ShaderMaterial",this.defines={},this.uniforms={},this.uniformsGroups=[],this.vertexShader=q0,this.fragmentShader=Y0,this.linewidth=1,this.wireframe=!1,this.wireframeLinewidth=1,this.fog=!1,this.lights=!1,this.clipping=!1,this.forceSinglePass=!0,this.extensions={clipCullDistance:!1,multiDraw:!1},this.defaultAttributeValues={color:[1,1,1],uv:[0,0],uv1:[0,0]},this.index0AttributeName=void 0,this.uniformsNeedUpdate=!1,this.glslVersion=null,e!==void 0&&this.setValues(e)}copy(e){return super.copy(e),this.fragmentShader=e.fragmentShader,this.vertexShader=e.vertexShader,this.uniforms=tr(e.uniforms),this.uniformsGroups=X0(e.uniformsGroups),this.defines=Object.assign({},e.defines),this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.fog=e.fog,this.lights=e.lights,this.clipping=e.clipping,this.extensions=Object.assign({},e.extensions),this.glslVersion=e.glslVersion,this.defaultAttributeValues=Object.assign({},e.defaultAttributeValues),this.index0AttributeName=e.index0AttributeName,this.uniformsNeedUpdate=e.uniformsNeedUpdate,this}toJSON(e){let t=super.toJSON(e);t.glslVersion=this.glslVersion,t.uniforms={};for(let s in this.uniforms){let o=this.uniforms[s].value;o&&o.isTexture?t.uniforms[s]={type:"t",value:o.toJSON(e).uuid}:o&&o.isColor?t.uniforms[s]={type:"c",value:o.getHex()}:o&&o.isVector2?t.uniforms[s]={type:"v2",value:o.toArray()}:o&&o.isVector3?t.uniforms[s]={type:"v3",value:o.toArray()}:o&&o.isVector4?t.uniforms[s]={type:"v4",value:o.toArray()}:o&&o.isMatrix3?t.uniforms[s]={type:"m3",value:o.toArray()}:o&&o.isMatrix4?t.uniforms[s]={type:"m4",value:o.toArray()}:t.uniforms[s]={value:o}}Object.keys(this.defines).length>0&&(t.defines=this.defines),t.vertexShader=this.vertexShader,t.fragmentShader=this.fragmentShader,t.lights=this.lights,t.clipping=this.clipping;let i={};for(let s in this.extensions)this.extensions[s]===!0&&(i[s]=!0);return Object.keys(i).length>0&&(t.extensions=i),t}fromJSON(e,t){if(super.fromJSON(e,t),e.uniforms!==void 0)for(let i in e.uniforms){let s=e.uniforms[i];switch(this.uniforms[i]={},s.type){case"t":this.uniforms[i].value=t[s.value]||null;break;case"c":this.uniforms[i].value=new Ne().setHex(s.value);break;case"v2":this.uniforms[i].value=new ce().fromArray(s.value);break;case"v3":this.uniforms[i].value=new M().fromArray(s.value);break;case"v4":this.uniforms[i].value=new ct().fromArray(s.value);break;case"m3":this.uniforms[i].value=new Ye().fromArray(s.value);break;case"m4":this.uniforms[i].value=new Ce().fromArray(s.value);break;default:this.uniforms[i].value=s.value}}if(e.defines!==void 0&&(this.defines=e.defines),e.vertexShader!==void 0&&(this.vertexShader=e.vertexShader),e.fragmentShader!==void 0&&(this.fragmentShader=e.fragmentShader),e.glslVersion!==void 0&&(this.glslVersion=e.glslVersion),e.extensions!==void 0)for(let i in e.extensions)this.extensions[i]=e.extensions[i];return e.lights!==void 0&&(this.lights=e.lights),e.clipping!==void 0&&(this.clipping=e.clipping),this}},Pr=class extends It{constructor(e){super(e),this.isRawShaderMaterial=!0,this.type="RawShaderMaterial"}},Ke=class extends Ai{constructor(e){super(),this.isMeshStandardMaterial=!0,this.type="MeshStandardMaterial",this.defines={STANDARD:""},this.color=new Ne(16777215),this.roughness=1,this.metalness=0,this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.emissive=new Ne(0),this.emissiveIntensity=1,this.emissiveMap=null,this.bumpMap=null,this.bumpScale=1,this.normalMap=null,this.normalMapType=uc,this.normalScale=new ce(1,1),this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.roughnessMap=null,this.metalnessMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Gt,this.envMapIntensity=1,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap="round",this.wireframeLinejoin="round",this.flatShading=!1,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.defines={STANDARD:""},this.color.copy(e.color),this.roughness=e.roughness,this.metalness=e.metalness,this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.emissive.copy(e.emissive),this.emissiveMap=e.emissiveMap,this.emissiveIntensity=e.emissiveIntensity,this.bumpMap=e.bumpMap,this.bumpScale=e.bumpScale,this.normalMap=e.normalMap,this.normalMapType=e.normalMapType,this.normalScale.copy(e.normalScale),this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.roughnessMap=e.roughnessMap,this.metalnessMap=e.metalnessMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.envMapIntensity=e.envMapIntensity,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.flatShading=e.flatShading,this.fog=e.fog,this}},qi=class extends Ke{constructor(e){super(),this.isMeshPhysicalMaterial=!0,this.defines={STANDARD:"",PHYSICAL:""},this.type="MeshPhysicalMaterial",this.anisotropyRotation=0,this.anisotropyMap=null,this.clearcoatMap=null,this.clearcoatRoughness=0,this.clearcoatRoughnessMap=null,this.clearcoatNormalScale=new ce(1,1),this.clearcoatNormalMap=null,this.diffuseRoughnessMap=null,this.ior=1.5,Object.defineProperty(this,"reflectivity",{get:function(){return lt(2.5*(this.ior-1)/(this.ior+1),0,1)},set:function(t){this.ior=(1+.4*t)/(1-.4*t)}}),this.iridescenceMap=null,this.iridescenceIOR=1.3,this.iridescenceThicknessMinimum=100,this.iridescenceThicknessMaximum=400,this.iridescenceThicknessMap=null,this.sheenColor=new Ne(0),this.sheenColorMap=null,this.sheenRoughness=1,this.sheenRoughnessMap=null,this.transmissionMap=null,this.thickness=0,this.thicknessMap=null,this.attenuationDistance=1/0,this.attenuationColor=new Ne(1,1,1),this.specularIntensity=1,this.specularIntensityMap=null,this.specularColor=new Ne(1,1,1),this.specularColorMap=null,this._anisotropy=0,this._clearcoat=0,this._diffuseRoughness=0,this._dispersion=0,this._iridescence=0,this._retroreflectivity=0,this._sheen=0,this._transmission=0,this.setValues(e)}get anisotropy(){return this._anisotropy}set anisotropy(e){this._anisotropy>0!=e>0&&this.version++,this._anisotropy=e}get clearcoat(){return this._clearcoat}set clearcoat(e){this._clearcoat>0!=e>0&&this.version++,this._clearcoat=e}get diffuseRoughness(){return this._diffuseRoughness}set diffuseRoughness(e){this._diffuseRoughness>0!=e>0&&this.version++,this._diffuseRoughness=e}get iridescence(){return this._iridescence}set iridescence(e){this._iridescence>0!=e>0&&this.version++,this._iridescence=e}get dispersion(){return this._dispersion}set dispersion(e){this._dispersion>0!=e>0&&this.version++,this._dispersion=e}get retroreflectivity(){return this._retroreflectivity}set retroreflectivity(e){this._retroreflectivity>0!=e>0&&this.version++,this._retroreflectivity=e}get sheen(){return this._sheen}set sheen(e){this._sheen>0!=e>0&&this.version++,this._sheen=e}get transmission(){return this._transmission}set transmission(e){this._transmission>0!=e>0&&this.version++,this._transmission=e}get iridescenceThicknessRange(){return Hs('MeshPhysicalMaterial: The "iridescenceThicknessRange" property has been replaced by "iridescenceThicknessMinimum" and "iridescenceThicknessMaximum".'),[this.iridescenceThicknessMinimum,this.iridescenceThicknessMaximum]}set iridescenceThicknessRange(e){Hs('MeshPhysicalMaterial: The "iridescenceThicknessRange" property has been replaced by "iridescenceThicknessMinimum" and "iridescenceThicknessMaximum".'),this.iridescenceThicknessMinimum=e[0],this.iridescenceThicknessMaximum=e[1]}copy(e){return super.copy(e),this.defines={STANDARD:"",PHYSICAL:""},this.anisotropy=e.anisotropy,this.anisotropyRotation=e.anisotropyRotation,this.anisotropyMap=e.anisotropyMap,this.clearcoat=e.clearcoat,this.clearcoatMap=e.clearcoatMap,this.clearcoatRoughness=e.clearcoatRoughness,this.clearcoatRoughnessMap=e.clearcoatRoughnessMap,this.clearcoatNormalMap=e.clearcoatNormalMap,this.clearcoatNormalScale.copy(e.clearcoatNormalScale),this.diffuseRoughness=e.diffuseRoughness,this.diffuseRoughnessMap=e.diffuseRoughnessMap,this.dispersion=e.dispersion,this.ior=e.ior,this.iridescence=e.iridescence,this.iridescenceMap=e.iridescenceMap,this.iridescenceIOR=e.iridescenceIOR,this.iridescenceThicknessMinimum=e.iridescenceThicknessMinimum,this.iridescenceThicknessMaximum=e.iridescenceThicknessMaximum,this.iridescenceThicknessMap=e.iridescenceThicknessMap,this.retroreflectivity=e.retroreflectivity,this.sheen=e.sheen,this.sheenColor.copy(e.sheenColor),this.sheenColorMap=e.sheenColorMap,this.sheenRoughness=e.sheenRoughness,this.sheenRoughnessMap=e.sheenRoughnessMap,this.transmission=e.transmission,this.transmissionMap=e.transmissionMap,this.thickness=e.thickness,this.thicknessMap=e.thicknessMap,this.attenuationDistance=e.attenuationDistance,this.attenuationColor.copy(e.attenuationColor),this.specularIntensity=e.specularIntensity,this.specularIntensityMap=e.specularIntensityMap,this.specularColor.copy(e.specularColor),this.specularColorMap=e.specularColorMap,this}};var dl=class extends Ai{constructor(e){super(),this.isMeshDepthMaterial=!0,this.type="MeshDepthMaterial",this.depthPacking=Pf,this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.wireframe=!1,this.wireframeLinewidth=1,this.setValues(e)}copy(e){return super.copy(e),this.depthPacking=e.depthPacking,this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this}},fl=class extends Ai{constructor(e){super(),this.isMeshDistanceMaterial=!0,this.type="MeshDistanceMaterial",this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.setValues(e)}copy(e){return super.copy(e),this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this}};function xr(n,e){return!n||n.constructor===e?n:typeof e.BYTES_PER_ELEMENT=="number"?new e(n):Array.prototype.slice.call(n)}function Ba(n){return n!==void 0&&n.inTangents!==void 0&&n.outTangents!==void 0}var ps=class{constructor(e,t,i,s){this.parameterPositions=e,this._cachedIndex=0,this.resultBuffer=s!==void 0?s:new t.constructor(i),this.sampleValues=t,this.valueSize=i,this.settings=null,this.DefaultSettings_={}}evaluate(e){let t=this.parameterPositions,i=this._cachedIndex,s=t[i],r=t[i-1];n:{e:{let o;t:{i:if(!(e<s)){for(let a=i+2;;){if(s===void 0){if(e<r)break i;return i=t.length,this._cachedIndex=i,this.copySampleValue_(i-1)}if(i===a)break;if(r=s,s=t[++i],e<s)break e}o=t.length;break t}if(!(e>=r)){let a=t[1];e<a&&(i=2,r=a);for(let l=i-2;;){if(r===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(i===l)break;if(s=r,r=t[--i-1],e>=r)break e}o=i,i=0;break t}break n}for(;i<o;){let a=i+o>>>1;e<t[a]?o=a:i=a+1}if(s=t[i],r=t[i-1],r===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(s===void 0)return i=t.length,this._cachedIndex=i,this.copySampleValue_(i-1)}this._cachedIndex=i,this.intervalChanged_(i,r,s)}return this.interpolate_(i,r,e,s)}getSettings_(){return this.settings||this.DefaultSettings_}copySampleValue_(e){let t=this.resultBuffer,i=this.sampleValues,s=this.valueSize,r=e*s;for(let o=0;o!==s;++o)t[o]=i[r+o];return t}interpolate_(){throw new Error("THREE.Interpolant: Call to abstract method.")}intervalChanged_(){}},pl=class extends ps{constructor(e,t,i,s){super(e,t,i,s),this._weightPrev=-0,this._offsetPrev=-0,this._weightNext=-0,this._offsetNext=-0,this.DefaultSettings_={endingStart:Eh,endingEnd:Eh}}intervalChanged_(e,t,i){let s=this.parameterPositions,r=e-2,o=e+1,a=s[r],l=s[o];if(a===void 0)switch(this.getSettings_().endingStart){case wh:r=e,a=2*t-i;break;case Th:r=s.length-2,a=t+s[r]-s[r+1];break;default:r=e,a=i}if(l===void 0)switch(this.getSettings_().endingEnd){case wh:o=e,l=2*i-t;break;case Th:o=1,l=i+s[1]-s[0];break;default:o=e-1,l=t}let c=(i-t)*.5,h=this.valueSize;this._weightPrev=c/(t-a),this._weightNext=c/(l-i),this._offsetPrev=r*h,this._offsetNext=o*h}interpolate_(e,t,i,s){let r=this.resultBuffer,o=this.sampleValues,a=this.valueSize,l=e*a,c=l-a,h=this._offsetPrev,d=this._offsetNext,u=this._weightPrev,f=this._weightNext,p=(i-t)/(s-t),v=p*p,g=v*p,m=-u*g+2*u*v-u*p,_=(1+u)*g+(-1.5-2*u)*v+(-.5+u)*p+1,T=(-1-f)*g+(1.5+f)*v+.5*p,y=f*g-f*v;for(let A=0;A!==a;++A)r[A]=m*o[h+A]+_*o[c+A]+T*o[l+A]+y*o[d+A];return r}},ml=class extends ps{constructor(e,t,i,s){super(e,t,i,s)}interpolate_(e,t,i,s){let r=this.resultBuffer,o=this.sampleValues,a=this.valueSize,l=e*a,c=l-a,h=(i-t)/(s-t),d=1-h;for(let u=0;u!==a;++u)r[u]=o[c+u]*d+o[l+u]*h;return r}},gl=class extends ps{constructor(e,t,i,s){super(e,t,i,s)}interpolate_(e){return this.copySampleValue_(e-1)}},xl=class extends ps{interpolate_(e,t,i,s){let r=this.resultBuffer,o=this.sampleValues,a=this.valueSize,l=e*a,c=l-a,h=this.inTangents,d=this.outTangents;if(!h||!d){let p=(i-t)/(s-t),v=1-p;for(let g=0;g!==a;++g)r[g]=o[c+g]*v+o[l+g]*p;return r}let u=a*2,f=e-1;for(let p=0;p!==a;++p){let v=o[c+p],g=o[l+p],m=f*u+p*2,_=d[m],T=d[m+1],y=e*u+p*2,A=h[y],w=h[y+1],x=$0(i,t,_,A,s);r[p]=Xf(x,v,T,w,g)}return r}};function Xf(n,e,t,i,s){let r=1-n;return r*r*r*e+3*r*r*n*t+3*r*n*n*i+n*n*n*s}function J0(n,e,t,i,s){let r=1-n;return 3*r*r*(t-e)+6*r*n*(i-t)+3*n*n*(s-i)}function $0(n,e,t,i,s){let r=(n-e)/(s-e);for(let o=0;o<8;o++){let a=Xf(r,e,t,i,s)-n;if(Math.abs(a)<1e-10)break;let l=J0(r,e,t,i,s);if(Math.abs(l)<1e-10)break;r=Math.max(0,Math.min(1,r-a/l))}return r}var $n=class{constructor(e,t,i,s){if(e===void 0)throw new Error("THREE.KeyframeTrack: track name is undefined");if(t===void 0||t.length===0)throw new Error("THREE.KeyframeTrack: no keyframes in track named "+e);this.name=e,this.times=xr(t,this.TimeBufferType),this.values=xr(i,this.ValueBufferType),this.setInterpolation(s||this.DefaultInterpolation)}static toJSON(e){let t=e.constructor,i;if(t.toJSON!==this.toJSON)i=t.toJSON(e);else{i={name:e.name,times:xr(e.times,Array),values:xr(e.values,Array)};let s=e.getInterpolation();s!==e.DefaultInterpolation&&(i.interpolation=s),Ba(e.settings)&&(i.settings={inTangents:xr(e.settings.inTangents,Array),outTangents:xr(e.settings.outTangents,Array)})}return i.type=e.ValueTypeName,i}InterpolantFactoryMethodDiscrete(e){return new gl(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodLinear(e){return new ml(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodSmooth(e){return new pl(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodBezier(e){let t=new xl(this.times,this.values,this.getValueSize(),e);return this.settings&&(t.inTangents=this.settings.inTangents,t.outTangents=this.settings.outTangents),t}setInterpolation(e){let t;switch(e){case uo:t=this.InterpolantFactoryMethodDiscrete;break;case ja:t=this.InterpolantFactoryMethodLinear;break;case Ha:t=this.InterpolantFactoryMethodSmooth;break;case Sh:t=this.InterpolantFactoryMethodBezier;break}if(t===void 0){let i="unsupported interpolation for "+this.ValueTypeName+" keyframe track named "+this.name;if(this.createInterpolant===void 0)if(e!==this.DefaultInterpolation)this.setInterpolation(this.DefaultInterpolation);else throw new Error(i);return qe("KeyframeTrack:",i),this}return this.createInterpolant=t,this}getInterpolation(){switch(this.createInterpolant){case this.InterpolantFactoryMethodDiscrete:return uo;case this.InterpolantFactoryMethodLinear:return ja;case this.InterpolantFactoryMethodSmooth:return Ha;case this.InterpolantFactoryMethodBezier:return Sh}}getValueSize(){return this.values.length/this.times.length}shift(e){if(e!==0){let t=this.times;for(let i=0,s=t.length;i!==s;++i)t[i]+=e;Ba(this.settings)&&(jd(this.settings.inTangents,e),jd(this.settings.outTangents,e))}return this}scale(e){if(e!==1){let t=this.times;for(let i=0,s=t.length;i!==s;++i)t[i]*=e;Ba(this.settings)&&(Kd(this.settings.inTangents,e),Kd(this.settings.outTangents,e))}return this}trim(e,t){let i=this.times,s=i.length,r=0,o=s-1;for(;r!==s&&i[r]<e;)++r;for(;o!==-1&&i[o]>t;)--o;if(++o,r!==0||o!==s){r>=o&&(o=Math.max(o,1),r=o-1);let a=this.getValueSize();this.times=i.slice(r,o),this.values=this.values.slice(r*a,o*a)}return this}validate(){let e=!0,t=this.getValueSize();t-Math.floor(t)!==0&&(je("KeyframeTrack: Invalid value size in track.",this),e=!1);let i=this.times,s=this.values,r=i.length;r===0&&(je("KeyframeTrack: Track is empty.",this),e=!1);let o=null;for(let a=0;a!==r;a++){let l=i[a];if(typeof l=="number"&&isNaN(l)){je("KeyframeTrack: Time is not a valid number.",this,a,l),e=!1;break}if(o!==null&&o>l){je("KeyframeTrack: Out of order keys.",this,a,l,o),e=!1;break}o=l}if(s!==void 0&&p0(s))for(let a=0,l=s.length;a!==l;++a){let c=s[a];if(isNaN(c)){je("KeyframeTrack: Value is not a valid number.",this,a,c),e=!1;break}}return e}optimize(){let e=this.times.slice(),t=this.values.slice(),i=this.getValueSize(),s=this.getInterpolation()===Ha,r=e.length-1,o=1;for(let a=1;a<r;++a){let l=!1,c=e[a],h=e[a+1];if(c!==h&&(a!==1||c!==e[0]))if(s)l=!0;else{let d=a*i,u=d-i,f=d+i;for(let p=0;p!==i;++p){let v=t[d+p];if(v!==t[u+p]||v!==t[f+p]){l=!0;break}}}if(l){if(a!==o){e[o]=e[a];let d=a*i,u=o*i;for(let f=0;f!==i;++f)t[u+f]=t[d+f]}++o}}if(r>0){e[o]=e[r];for(let a=r*i,l=o*i,c=0;c!==i;++c)t[l+c]=t[a+c];++o}return o!==e.length?(this.times=e.slice(0,o),this.values=t.slice(0,o*i)):(this.times=e,this.values=t),this}clone(){let e=this.times.slice(),t=this.values.slice(),i=this.constructor,s=new i(this.name,e,t);return s.createInterpolant=this.createInterpolant,Ba(this.settings)&&(s.settings={inTangents:this.settings.inTangents.slice(),outTangents:this.settings.outTangents.slice()}),s}};function jd(n,e){for(let t=0,i=n.length;t!==i;t+=2)n[t]+=e}function Kd(n,e){for(let t=0,i=n.length;t!==i;t+=2)n[t]*=e}$n.prototype.ValueTypeName="";$n.prototype.TimeBufferType=Float32Array;$n.prototype.ValueBufferType=Float32Array;$n.prototype.DefaultInterpolation=ja;var ms=class extends $n{constructor(e,t,i){super(e,t,i)}};ms.prototype.ValueTypeName="bool";ms.prototype.ValueBufferType=Array;ms.prototype.DefaultInterpolation=uo;ms.prototype.InterpolantFactoryMethodLinear=void 0;ms.prototype.InterpolantFactoryMethodSmooth=void 0;var vl=class extends $n{constructor(e,t,i,s){super(e,t,i,s)}};vl.prototype.ValueTypeName="color";var _l=class extends $n{constructor(e,t,i,s){super(e,t,i,s)}};_l.prototype.ValueTypeName="number";var yl=class extends ps{constructor(e,t,i,s){super(e,t,i,s)}interpolate_(e,t,i,s){let r=this.resultBuffer,o=this.sampleValues,a=this.valueSize,l=(i-t)/(s-t),c=e*a;for(let h=c+a;c!==h;c+=4)Pt.slerpFlat(r,0,o,c-a,o,c,l);return r}},Io=class extends $n{constructor(e,t,i,s){super(e,t,i,s)}InterpolantFactoryMethodLinear(e){return new yl(this.times,this.values,this.getValueSize(),e)}};Io.prototype.ValueTypeName="quaternion";Io.prototype.InterpolantFactoryMethodSmooth=void 0;var gs=class extends $n{constructor(e,t,i){super(e,t,i)}};gs.prototype.ValueTypeName="string";gs.prototype.ValueBufferType=Array;gs.prototype.DefaultInterpolation=uo;gs.prototype.InterpolantFactoryMethodLinear=void 0;gs.prototype.InterpolantFactoryMethodSmooth=void 0;var Ml=class extends $n{constructor(e,t,i,s){super(e,t,i,s)}};Ml.prototype.ValueTypeName="vector";var bl=class{constructor(e,t,i){let s=this,r=!1,o=0,a=0,l,c=[];this.onStart=void 0,this.onLoad=e,this.onProgress=t,this.onError=i,this._abortController=null,this.itemStart=function(h){a++,r===!1&&s.onStart!==void 0&&s.onStart(h,o,a),r=!0},this.itemEnd=function(h){o++,s.onProgress!==void 0&&s.onProgress(h,o,a),o===a&&(r=!1,s.onLoad!==void 0&&s.onLoad())},this.itemError=function(h){s.onError!==void 0&&s.onError(h)},this.resolveURL=function(h){return h=h.normalize("NFC"),l?l(h):h},this.setURLModifier=function(h){return l=h,this},this.addHandler=function(h,d){return c.push(h,d),this},this.removeHandler=function(h){let d=c.indexOf(h);return d!==-1&&c.splice(d,2),this},this.getHandler=function(h){for(let d=0,u=c.length;d<u;d+=2){let f=c[d],p=c[d+1];if(f.global&&(f.lastIndex=0),f.test(h))return p}return null},this.abort=function(){return this.abortController.abort(),this._abortController=null,this}}get abortController(){return this._abortController||(this._abortController=new AbortController),this._abortController}},qf=new bl,Sl=class{constructor(e){this.manager=e!==void 0?e:qf,this.crossOrigin="anonymous",this.withCredentials=!1,this.path="",this.resourcePath="",this.requestHeader={},this.priority="auto",this.cache="default",typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("observe",{detail:this}))}load(){}loadAsync(e,t){let i=this;return new Promise(function(s,r){i.load(e,s,t,r)})}parse(){}setCrossOrigin(e){return this.crossOrigin=e,this}setWithCredentials(e){return this.withCredentials=e,this}setPath(e){return this.path=e,this}setResourcePath(e){return this.resourcePath=e,this}setRequestHeader(e){return this.requestHeader=e,this}setPriority(e){return this.priority=e,this}setCache(e){return this.cache=e,this}abort(){return this}};Sl.DEFAULT_MATERIAL_NAME="__DEFAULT";var Js=class extends Kt{static registerNode(e){this.prototype._lightNode=e}constructor(e,t=1){super(),this.isLight=!0,this.type="Light",this.color=new Ne(e),this.intensity=t}copy(e,t){return super.copy(e,t),this.color.copy(e.color),this.intensity=e.intensity,this}toJSON(e){let t=super.toJSON(e);return t.object.color=this.color.getHex(),t.object.intensity=this.intensity,t}},ci=class extends Js{constructor(e,t,i){super(e,i),this.isHemisphereLight=!0,this.type="HemisphereLight",this.position.copy(Kt.DEFAULT_UP),this.updateMatrix(),this.groundColor=new Ne(t)}copy(e,t){return super.copy(e,t),this.groundColor.copy(e.groundColor),this}toJSON(e){let t=super.toJSON(e);return t.object.groundColor=this.groundColor.getHex(),t}},bh=new Ce,Qd=new M,ef=new M,Ir=class{constructor(e){this.camera=e,this.intensity=1,this.bias=0,this.biasNode=null,this.normalBias=0,this.radius=1,this.blurSamples=8,this.mapSize=new ce(512,512),this.mapType=zn,this.map=null,this.mapPass=null,this.matrix=new Ce,this.autoUpdate=!0,this.needsUpdate=!1,this._frustum=new us,this._frameExtents=new ce(1,1),this._viewportCount=1,this._viewports=[new ct(0,0,1,1)]}getViewportCount(){return this._viewportCount}getCamera(){return this.camera}getFrustum(){return this._frustum}updateMatrices(e){let t=this.camera;Qd.setFromMatrixPosition(e.matrixWorld),t.position.copy(Qd),ef.setFromMatrixPosition(e.target.matrixWorld),t.lookAt(ef),t.updateMatrixWorld(),this._updateMatrix(t,this.matrix,this._frustum)}_updateMatrix(e,t,i,s){bh.multiplyMatrices(e.projectionMatrix,e.matrixWorldInverse),i.setFromProjectionMatrix(bh,e.coordinateSystem,e.reversedDepth);let r=this._frameExtents,o=s?s.z/r.x:1,a=s?s.w/r.y:1,l=s?s.x/r.x:0,c=s?s.y/r.y:0;e.coordinateSystem===br||e.reversedDepth?t.set(.5*o,0,0,.5*o+l,0,.5*a,0,.5*a+c,0,0,1,0,0,0,0,1):t.set(.5*o,0,0,.5*o+l,0,.5*a,0,.5*a+c,0,0,.5,.5,0,0,0,1),t.multiply(bh)}getViewport(e){return this._viewports[e]}getFrameExtents(){return this._frameExtents}dispose(){this.map&&this.map.dispose(),this.mapPass&&this.mapPass.dispose()}copy(e){return this.camera=e.camera.clone(),this.intensity=e.intensity,this.bias=e.bias,this.radius=e.radius,this.autoUpdate=e.autoUpdate,this.needsUpdate=e.needsUpdate,this.normalBias=e.normalBias,this.blurSamples=e.blurSamples,this.mapSize.copy(e.mapSize),this.mapType=e.mapType,this.biasNode=e.biasNode,this}clone(){return new this.constructor().copy(this)}toJSON(){let e={};return e.intensity=this.intensity,e.bias=this.bias,e.normalBias=this.normalBias,e.radius=this.radius,e.blurSamples=this.blurSamples,e.mapSize=this.mapSize.toArray(),e.mapType=this.mapType,e.camera=this.camera.toJSON(!1).object,delete e.camera.matrix,e}},ka=new M,za=new Pt,bi=new M,Lo=class extends Kt{constructor(){super(),this.isCamera=!0,this.type="Camera",this.matrixWorldInverse=new Ce,this.projectionMatrix=new Ce,this.projectionMatrixInverse=new Ce,this.coordinateSystem=ai,this._reversedDepth=!1}get reversedDepth(){return this._reversedDepth}copy(e,t){return super.copy(e,t),this.matrixWorldInverse.copy(e.matrixWorldInverse),this.projectionMatrix.copy(e.projectionMatrix),this.projectionMatrixInverse.copy(e.projectionMatrixInverse),this.coordinateSystem=e.coordinateSystem,this}getWorldDirection(e){return super.getWorldDirection(e).negate()}updateMatrixWorld(e){super.updateMatrixWorld(e),this.matrixWorld.decompose(ka,za,bi),bi.x===1&&bi.y===1&&bi.z===1?this.matrixWorldInverse.copy(this.matrixWorld).invert():this.matrixWorldInverse.compose(ka,za,bi.set(1,1,1)).invert()}updateWorldMatrix(e,t,i=!1){super.updateWorldMatrix(e,t,i),this.matrixWorld.decompose(ka,za,bi),bi.x===1&&bi.y===1&&bi.z===1?this.matrixWorldInverse.copy(this.matrixWorld).invert():this.matrixWorldInverse.compose(ka,za,bi.set(1,1,1)).invert()}clone(){return new this.constructor().copy(this)}},cs=new M,tf=new ce,nf=new ce,St=class extends Lo{constructor(e=50,t=1,i=.1,s=2e3){super(),this.isPerspectiveCamera=!0,this.type="PerspectiveCamera",this.fov=e,this.zoom=1,this.near=i,this.far=s,this.focus=10,this.aspect=t,this.view=null,this.filmGauge=35,this.filmOffset=0,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.fov=e.fov,this.zoom=e.zoom,this.near=e.near,this.far=e.far,this.focus=e.focus,this.aspect=e.aspect,this.view=e.view===null?null:Object.assign({},e.view),this.filmGauge=e.filmGauge,this.filmOffset=e.filmOffset,this}setFocalLength(e){let t=.5*this.getFilmHeight()/e;this.fov=go*2*Math.atan(t),this.updateProjectionMatrix()}getFocalLength(){let e=Math.tan(jc*.5*this.fov);return .5*this.getFilmHeight()/e}getEffectiveFOV(){return go*2*Math.atan(Math.tan(jc*.5*this.fov)/this.zoom)}getFilmWidth(){return this.filmGauge*Math.min(this.aspect,1)}getFilmHeight(){return this.filmGauge/Math.max(this.aspect,1)}getViewBounds(e,t,i){cs.set(-1,-1,.5).applyMatrix4(this.projectionMatrixInverse),t.set(cs.x,cs.y).multiplyScalar(-e/cs.z),cs.set(1,1,.5).applyMatrix4(this.projectionMatrixInverse),i.set(cs.x,cs.y).multiplyScalar(-e/cs.z)}getViewSize(e,t){return this.getViewBounds(e,tf,nf),t.subVectors(nf,tf)}setViewOffset(e,t,i,s,r,o){this.aspect=e/t,this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=i,this.view.offsetY=s,this.view.width=r,this.view.height=o,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){let e=this.near,t=e*Math.tan(jc*.5*this.fov)/this.zoom,i=2*t,s=this.aspect*i,r=-.5*s,o=this.view;if(this.view!==null&&this.view.enabled){let l=o.fullWidth,c=o.fullHeight;r+=o.offsetX*s/l,t-=o.offsetY*i/c,s*=o.width/l,i*=o.height/c}let a=this.filmOffset;a!==0&&(r+=e*a/this.getFilmWidth()),this.projectionMatrix.makePerspective(r,r+s,t,t-i,e,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){let t=super.toJSON(e);return t.object.fov=this.fov,t.object.zoom=this.zoom,t.object.near=this.near,t.object.far=this.far,t.object.focus=this.focus,t.object.aspect=this.aspect,this.view!==null&&(t.object.view=Object.assign({},this.view)),t.object.filmGauge=this.filmGauge,t.object.filmOffset=this.filmOffset,t}},Rh=class extends Ir{constructor(){super(new St(50,1,.5,500)),this.isSpotLightShadow=!0,this.focus=1,this.aspect=1}updateMatrices(e){let t=this.camera,i=go*2*e.angle*this.focus,s=this.mapSize.width/this.mapSize.height*this.aspect,r=e.distance||t.far;(i!==t.fov||s!==t.aspect||r!==t.far)&&(t.fov=i,t.aspect=s,t.far=r,t.updateProjectionMatrix()),super.updateMatrices(e)}copy(e){return super.copy(e),this.focus=e.focus,this.aspect=e.aspect,this}toJSON(){let e=super.toJSON();return e.focus=this.focus,e.aspect=this.aspect,e}},hi=class extends Js{constructor(e,t,i=0,s=Math.PI/3,r=0,o=2){super(e,t),this.isSpotLight=!0,this.type="SpotLight",this.position.copy(Kt.DEFAULT_UP),this.updateMatrix(),this.target=new Kt,this.distance=i,this.angle=s,this.penumbra=r,this.decay=o,this.map=null,this.shadow=new Rh}get power(){return this.intensity*Math.PI}set power(e){this.intensity=e/Math.PI}dispose(){super.dispose(),this.shadow.dispose()}copy(e,t){return super.copy(e,t),this.distance=e.distance,this.angle=e.angle,this.penumbra=e.penumbra,this.decay=e.decay,this.target=e.target.clone(),this.map=e.map,this.shadow=e.shadow.clone(),this}toJSON(e){let t=super.toJSON(e);return t.object.distance=this.distance,t.object.angle=this.angle,t.object.decay=this.decay,t.object.penumbra=this.penumbra,t.object.target=this.target.uuid,this.map&&this.map.isTexture&&(t.object.map=this.map.toJSON(e).uuid),t.object.shadow=this.shadow.toJSON(),t}},Ch=class extends Ir{constructor(){super(new St(90,1,.5,500)),this.isPointLightShadow=!0}},Yi=class extends Js{constructor(e,t,i=0,s=2){super(e,t),this.isPointLight=!0,this.type="PointLight",this.distance=i,this.decay=s,this.shadow=new Ch}get power(){return this.intensity*4*Math.PI}set power(e){this.intensity=e/(4*Math.PI)}dispose(){super.dispose(),this.shadow.dispose()}copy(e,t){return super.copy(e,t),this.distance=e.distance,this.decay=e.decay,this.shadow=e.shadow.clone(),this}toJSON(e){let t=super.toJSON(e);return t.object.distance=this.distance,t.object.decay=this.decay,t.object.shadow=this.shadow.toJSON(),t}},$s=class extends Lo{constructor(e=-1,t=1,i=1,s=-1,r=.1,o=2e3){super(),this.isOrthographicCamera=!0,this.type="OrthographicCamera",this.zoom=1,this.view=null,this.left=e,this.right=t,this.top=i,this.bottom=s,this.near=r,this.far=o,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.left=e.left,this.right=e.right,this.top=e.top,this.bottom=e.bottom,this.near=e.near,this.far=e.far,this.zoom=e.zoom,this.view=e.view===null?null:Object.assign({},e.view),this}setViewOffset(e,t,i,s,r,o){this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=i,this.view.offsetY=s,this.view.width=r,this.view.height=o,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){let e=(this.right-this.left)/(2*this.zoom),t=(this.top-this.bottom)/(2*this.zoom),i=(this.right+this.left)/2,s=(this.top+this.bottom)/2,r=i-e,o=i+e,a=s+t,l=s-t;if(this.view!==null&&this.view.enabled){let c=(this.right-this.left)/this.view.fullWidth/this.zoom,h=(this.top-this.bottom)/this.view.fullHeight/this.zoom;r+=c*this.view.offsetX,o=r+c*this.view.width,a-=h*this.view.offsetY,l=a-h*this.view.height}this.projectionMatrix.makeOrthographic(r,o,a,l,this.near,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){let t=super.toJSON(e);return t.object.zoom=this.zoom,t.object.left=this.left,t.object.right=this.right,t.object.top=this.top,t.object.bottom=this.bottom,t.object.near=this.near,t.object.far=this.far,this.view!==null&&(t.object.view=Object.assign({},this.view)),t}},Ph=class extends Ir{constructor(){super(new $s(-5,5,5,-5,.5,500)),this.isDirectionalLightShadow=!0}},Zn=class extends Js{constructor(e,t){super(e,t),this.isDirectionalLight=!0,this.type="DirectionalLight",this.position.copy(Kt.DEFAULT_UP),this.updateMatrix(),this.target=new Kt,this.shadow=new Ph}dispose(){super.dispose(),this.shadow.dispose()}copy(e){return super.copy(e),this.target=e.target.clone(),this.shadow=e.shadow.clone(),this}toJSON(e){let t=super.toJSON(e);return t.object.shadow=this.shadow.toJSON(),t.object.target=this.target.uuid,t}};var vr=-90,_r=1,Ji=class extends Kt{constructor(e,t,i){super(),this.type="CubeCamera",this.renderTarget=i,this.coordinateSystem=null,this.activeMipmapLevel=0;let s=new St(vr,_r,e,t);s.layers=this.layers,this.add(s);let r=new St(vr,_r,e,t);r.layers=this.layers,this.add(r);let o=new St(vr,_r,e,t);o.layers=this.layers,this.add(o);let a=new St(vr,_r,e,t);a.layers=this.layers,this.add(a);let l=new St(vr,_r,e,t);l.layers=this.layers,this.add(l);let c=new St(vr,_r,e,t);c.layers=this.layers,this.add(c)}updateCoordinateSystem(){let e=this.coordinateSystem,t=this.children.concat(),[i,s,r,o,a,l]=t;for(let c of t)this.remove(c);if(e===ai)i.up.set(0,1,0),i.lookAt(1,0,0),s.up.set(0,1,0),s.lookAt(-1,0,0),r.up.set(0,0,-1),r.lookAt(0,1,0),o.up.set(0,0,1),o.lookAt(0,-1,0),a.up.set(0,1,0),a.lookAt(0,0,1),l.up.set(0,1,0),l.lookAt(0,0,-1);else if(e===br)i.up.set(0,-1,0),i.lookAt(-1,0,0),s.up.set(0,-1,0),s.lookAt(1,0,0),r.up.set(0,0,1),r.lookAt(0,1,0),o.up.set(0,0,-1),o.lookAt(0,-1,0),a.up.set(0,-1,0),a.lookAt(0,0,1),l.up.set(0,-1,0),l.lookAt(0,0,-1);else throw new Error("THREE.CubeCamera.updateCoordinateSystem(): Invalid coordinate system: "+e);for(let c of t)this.add(c),c.updateMatrixWorld()}update(e,t){this.parent===null&&this.updateMatrixWorld();let{renderTarget:i,activeMipmapLevel:s}=this;this.coordinateSystem!==e.coordinateSystem&&(this.coordinateSystem=e.coordinateSystem,this.updateCoordinateSystem());let[r,o,a,l,c,h]=this.children,d=e.getRenderTarget(),u=e.getActiveCubeFace(),f=e.getActiveMipmapLevel(),p=e.xr.enabled;e.xr.enabled=!1;let v=i.texture.mipmapsAutoUpdate;i.texture.mipmapsAutoUpdate=!1;let g=!1;e.isWebGLRenderer===!0?g=e.state.buffers.depth.getReversed():g=e.reversedDepthBuffer,e.setRenderTarget(i,0,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,r),e.setRenderTarget(i,1,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,o),e.setRenderTarget(i,2,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,a),e.setRenderTarget(i,3,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,l),e.setRenderTarget(i,4,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,c),i.texture.mipmapsAutoUpdate=v,e.setRenderTarget(i,5,s),g&&e.autoClear===!1&&e.clearDepth(),e.render(t,h),e.setRenderTarget(d,u,f),e.xr.enabled=p,i.texture.needsPMREMUpdate=!0}},El=class extends St{constructor(e=[]){super(),this.isArrayCamera=!0,this.isMultiViewCamera=!1,this.cameras=e,this.perCameraFrustumCulled=!1}},No=class{constructor(){this._previousTime=0,this._currentTime=0,this._startTime=performance.now(),this._delta=0,this._elapsed=0,this._timescale=1,this._document=null,this._pageVisibilityHandler=null}connect(e){this._document=e,e.hidden!==void 0&&(this._pageVisibilityHandler=Z0.bind(this),e.addEventListener("visibilitychange",this._pageVisibilityHandler,!1))}disconnect(){this._pageVisibilityHandler!==null&&(this._document.removeEventListener("visibilitychange",this._pageVisibilityHandler),this._pageVisibilityHandler=null),this._document=null}getDelta(){return this._delta/1e3}getElapsed(){return this._elapsed/1e3}getTimescale(){return this._timescale}setTimescale(e){return this._timescale=e,this}reset(){return this._currentTime=performance.now()-this._startTime,this}dispose(){this.disconnect()}update(e){return this._pageVisibilityHandler!==null&&this._document.hidden===!0?this._delta=0:(this._previousTime=this._currentTime,this._currentTime=(e!==void 0?e:performance.now())-this._startTime,this._delta=(this._currentTime-this._previousTime)*this._timescale,this._elapsed+=this._delta),this}};function Z0(){this._document.hidden===!1&&this.reset()}var nu="\\[\\]\\.:\\/",j0=new RegExp("["+nu+"]","g"),iu="[^"+nu+"]",K0="[^"+nu.replace("\\.","")+"]",Q0=/((?:WC+[\/:])*)/.source.replace("WC",iu),eg=/(WCOD+)?/.source.replace("WCOD",K0),tg=/(?:\.(WC+)(?:\[(.+)\])?)?/.source.replace("WC",iu),ng=/\.(WC+)(?:\[(.+)\])?/.source.replace("WC",iu),ig=new RegExp("^"+Q0+eg+tg+ng+"$"),sg=["material","materials","bones","map"],Ih=class{constructor(e,t,i){let s=i||Ft.parseTrackName(t);this._targetGroup=e,this._bindings=e.subscribe_(t,s)}getValue(e,t){this.bind();let i=this._targetGroup.nCachedObjects_,s=this._bindings[i];s!==void 0&&s.getValue(e,t)}setValue(e,t){let i=this._bindings;for(let s=this._targetGroup.nCachedObjects_,r=i.length;s!==r;++s)i[s].setValue(e,t)}bind(){let e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,i=e.length;t!==i;++t)e[t].bind()}unbind(){let e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,i=e.length;t!==i;++t)e[t].unbind()}},Ft=class n{constructor(e,t,i){this.path=t,this.parsedPath=i||n.parseTrackName(t),this.node=n.findNode(e,this.parsedPath.nodeName),this.rootNode=e,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}static create(e,t,i){return e&&e.isAnimationObjectGroup?new n.Composite(e,t,i):new n(e,t,i)}static sanitizeNodeName(e){return e.replace(/\s/g,"_").replace(j0,"")}static parseTrackName(e){let t=ig.exec(e);if(t===null)throw new Error("THREE.PropertyBinding: Cannot parse trackName: "+e);let i={nodeName:t[2],objectName:t[3],objectIndex:t[4],propertyName:t[5],propertyIndex:t[6]},s=i.nodeName&&i.nodeName.lastIndexOf(".");if(s!==void 0&&s!==-1){let r=i.nodeName.substring(s+1);sg.indexOf(r)!==-1&&(i.nodeName=i.nodeName.substring(0,s),i.objectName=r)}if(i.propertyName===null||i.propertyName.length===0)throw new Error("THREE.PropertyBinding: can not parse propertyName from trackName: "+e);return i}static findNode(e,t){if(t===void 0||t===""||t==="."||t===-1||t===e.name||t===e.uuid)return e;if(e.skeleton){let i=e.skeleton.getBoneByName(t);if(i!==void 0)return i}if(e.children){let i=function(r){for(let o=0;o<r.length;o++){let a=r[o];if(a.name===t||a.uuid===t)return a;let l=i(a.children);if(l)return l}return null},s=i(e.children);if(s)return s}return null}_getValue_unavailable(){}_setValue_unavailable(){}_getValue_direct(e,t){e[t]=this.targetObject[this.propertyName]}_getValue_array(e,t){let i=this.resolvedProperty;for(let s=0,r=i.length;s!==r;++s)e[t++]=i[s]}_getValue_arrayElement(e,t){e[t]=this.resolvedProperty[this.propertyIndex]}_getValue_toArray(e,t){this.resolvedProperty.toArray(e,t)}_setValue_direct(e,t){this.targetObject[this.propertyName]=e[t]}_setValue_direct_setNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.needsUpdate=!0}_setValue_direct_setMatrixWorldNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_array(e,t){let i=this.resolvedProperty;for(let s=0,r=i.length;s!==r;++s)i[s]=e[t++]}_setValue_array_setNeedsUpdate(e,t){let i=this.resolvedProperty;for(let s=0,r=i.length;s!==r;++s)i[s]=e[t++];this.targetObject.needsUpdate=!0}_setValue_array_setMatrixWorldNeedsUpdate(e,t){let i=this.resolvedProperty;for(let s=0,r=i.length;s!==r;++s)i[s]=e[t++];this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_arrayElement(e,t){this.resolvedProperty[this.propertyIndex]=e[t]}_setValue_arrayElement_setNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.needsUpdate=!0}_setValue_arrayElement_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_fromArray(e,t){this.resolvedProperty.fromArray(e,t)}_setValue_fromArray_setNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.needsUpdate=!0}_setValue_fromArray_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.matrixWorldNeedsUpdate=!0}_getValue_unbound(e,t){this.bind(),this.getValue(e,t)}_setValue_unbound(e,t){this.bind(),this.setValue(e,t)}bind(){let e=this.node,t=this.parsedPath,i=t.objectName,s=t.propertyName,r=t.propertyIndex;if(e||(e=n.findNode(this.rootNode,t.nodeName),this.node=e),this.getValue=this._getValue_unavailable,this.setValue=this._setValue_unavailable,!e){qe("PropertyBinding: No target node found for track: "+this.path+".");return}if(i){let c=t.objectIndex;switch(i){case"materials":if(!e.material){je("PropertyBinding: Can not bind to material as node does not have a material.",this);return}if(!e.material.materials){je("PropertyBinding: Can not bind to material.materials as node.material does not have a materials array.",this);return}e=e.material.materials;break;case"bones":if(!e.skeleton){je("PropertyBinding: Can not bind to bones as node does not have a skeleton.",this);return}e=e.skeleton.bones;for(let h=0;h<e.length;h++)if(e[h].name===c){c=h;break}break;case"map":if("map"in e){e=e.map;break}if(!e.material){je("PropertyBinding: Can not bind to material as node does not have a material.",this);return}if(!e.material.map){je("PropertyBinding: Can not bind to material.map as node.material does not have a map.",this);return}e=e.material.map;break;default:if(e[i]===void 0){je("PropertyBinding: Can not bind to objectName of node undefined.",this);return}e=e[i]}if(c!==void 0){if(e[c]===void 0){je("PropertyBinding: Trying to bind to objectIndex of objectName, but is undefined.",this,e);return}e=e[c]}}let o=e[s];if(o===void 0){let c=t.nodeName;je("PropertyBinding: Trying to update property for track: "+c+"."+s+" but it wasn't found.",e);return}let a=this.Versioning.None;this.targetObject=e,e.isMaterial===!0?a=this.Versioning.NeedsUpdate:e.isObject3D===!0&&(a=this.Versioning.MatrixWorldNeedsUpdate);let l=this.BindingType.Direct;if(r!==void 0){if(s==="morphTargetInfluences"){if(!e.geometry){je("PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.",this);return}if(!e.geometry.morphAttributes){je("PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.morphAttributes.",this);return}e.morphTargetDictionary[r]!==void 0&&(r=e.morphTargetDictionary[r])}l=this.BindingType.ArrayElement,this.resolvedProperty=o,this.propertyIndex=r}else o.fromArray!==void 0&&o.toArray!==void 0?(l=this.BindingType.HasFromToArray,this.resolvedProperty=o):Array.isArray(o)?(l=this.BindingType.EntireArray,this.resolvedProperty=o):this.propertyName=s;this.getValue=this.GetterByBindingType[l],this.setValue=this.SetterByBindingTypeAndVersioning[l][a]}unbind(){this.node=null,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}};Ft.Composite=Ih;Ft.prototype.BindingType={Direct:0,EntireArray:1,ArrayElement:2,HasFromToArray:3};Ft.prototype.Versioning={None:0,NeedsUpdate:1,MatrixWorldNeedsUpdate:2};Ft.prototype.GetterByBindingType=[Ft.prototype._getValue_direct,Ft.prototype._getValue_array,Ft.prototype._getValue_arrayElement,Ft.prototype._getValue_toArray];Ft.prototype.SetterByBindingTypeAndVersioning=[[Ft.prototype._setValue_direct,Ft.prototype._setValue_direct_setNeedsUpdate,Ft.prototype._setValue_direct_setMatrixWorldNeedsUpdate],[Ft.prototype._setValue_array,Ft.prototype._setValue_array_setNeedsUpdate,Ft.prototype._setValue_array_setMatrixWorldNeedsUpdate],[Ft.prototype._setValue_arrayElement,Ft.prototype._setValue_arrayElement_setNeedsUpdate,Ft.prototype._setValue_arrayElement_setMatrixWorldNeedsUpdate],[Ft.prototype._setValue_fromArray,Ft.prototype._setValue_fromArray_setNeedsUpdate,Ft.prototype._setValue_fromArray_setMatrixWorldNeedsUpdate]];var F1=new Float32Array(1);var sf=new Ce,pn=class{constructor(e,t,i=0,s=1/0){this.ray=new Vs(e,t),this.near=i,this.far=s,this.camera=null,this.layers=new wr,this.params={Mesh:{},Line:{threshold:1},LOD:{},Points:{threshold:1},Sprite:{}}}set(e,t){this.ray.set(e,t)}setFromCamera(e,t){t.isPerspectiveCamera?(this.ray.origin.setFromMatrixPosition(t.matrixWorld),this.ray.direction.set(e.x,e.y,.5).unproject(t).sub(this.ray.origin).normalize(),this.camera=t):t.isOrthographicCamera?(this.ray.origin.set(e.x,e.y,t.projectionMatrix.elements[14]).unproject(t),this.ray.direction.set(0,0,-1).transformDirection(t.matrixWorld),this.camera=t):je("Raycaster: Unsupported camera type: "+t.type)}setFromXRController(e){return sf.identity().extractRotation(e.matrixWorld),this.ray.origin.setFromMatrixPosition(e.matrixWorld),this.ray.direction.set(0,0,-1).applyMatrix4(sf),this}intersectObject(e,t=!0,i=[]){return Lh(e,this,i,t),i.sort(rf),i}intersectObjects(e,t=!0,i=[]){for(let s=0,r=e.length;s<r;s++)Lh(e[s],this,i,t);return i.sort(rf),i}};function rf(n,e){return n.distance-e.distance}function Lh(n,e,t,i){let s=!0;if(n.layers.test(e.layers)&&n.raycast(e,t)===!1&&(s=!1),s===!0&&i===!0){let r=n.children;for(let o=0,a=r.length;o<a;o++)Lh(r[o],e,t,!0)}}var Nh=class{static{this.prototype.isMatrix2=!0}constructor(e,t,i,s){this.elements=[1,0,0,1],e!==void 0&&this.set(e,t,i,s)}identity(){return this.set(1,0,0,1),this}fromArray(e,t=0){for(let i=0;i<4;i++)this.elements[i]=e[i+t];return this}set(e,t,i,s){let r=this.elements;return r[0]=e,r[2]=t,r[1]=i,r[3]=s,this}};function su(n,e,t,i){let s=rg(i);switch(t){case Xh:return n*e;case Il:return n*e/s.components*s.byteLength;case Ll:return n*e/s.components*s.byteLength;case _s:return n*e*2/s.components*s.byteLength;case Nl:return n*e*2/s.components*s.byteLength;case qh:return n*e*3/s.components*s.byteLength;case Nn:return n*e*4/s.components*s.byteLength;case Dl:return n*e*4/s.components*s.byteLength;case Ho:case Vo:return Math.floor((n+3)/4)*Math.floor((e+3)/4)*8;case Go:case Wo:return Math.floor((n+3)/4)*Math.floor((e+3)/4)*16;case Ul:case Bl:return Math.max(n,16)*Math.max(e,8)/4;case Fl:case Ol:return Math.max(n,8)*Math.max(e,8)/2;case kl:case zl:case Vl:case Gl:return Math.floor((n+3)/4)*Math.floor((e+3)/4)*8;case Hl:case Xo:case Wl:return Math.floor((n+3)/4)*Math.floor((e+3)/4)*16;case Xl:return Math.floor((n+3)/4)*Math.floor((e+3)/4)*16;case ql:return Math.floor((n+4)/5)*Math.floor((e+3)/4)*16;case Yl:return Math.floor((n+4)/5)*Math.floor((e+4)/5)*16;case Jl:return Math.floor((n+5)/6)*Math.floor((e+4)/5)*16;case $l:return Math.floor((n+5)/6)*Math.floor((e+5)/6)*16;case Zl:return Math.floor((n+7)/8)*Math.floor((e+4)/5)*16;case jl:return Math.floor((n+7)/8)*Math.floor((e+5)/6)*16;case Kl:return Math.floor((n+7)/8)*Math.floor((e+7)/8)*16;case Ql:return Math.floor((n+9)/10)*Math.floor((e+4)/5)*16;case ec:return Math.floor((n+9)/10)*Math.floor((e+5)/6)*16;case tc:return Math.floor((n+9)/10)*Math.floor((e+7)/8)*16;case nc:return Math.floor((n+9)/10)*Math.floor((e+9)/10)*16;case ic:return Math.floor((n+11)/12)*Math.floor((e+9)/10)*16;case sc:return Math.floor((n+11)/12)*Math.floor((e+11)/12)*16;case rc:case oc:case ac:return Math.ceil(n/4)*Math.ceil(e/4)*16;case lc:case cc:return Math.ceil(n/4)*Math.ceil(e/4)*8;case qo:case hc:return Math.ceil(n/4)*Math.ceil(e/4)*16}throw new Error(`Unable to determine texture byte length for ${t} format.`)}function rg(n){switch(n){case zn:case Hh:return{byteLength:1,components:1};case Dr:case Vh:case Qt:return{byteLength:2,components:1};case Cl:case Pl:return{byteLength:2,components:4};case xi:case Rl:case Hn:return{byteLength:4,components:1};case Gh:case Wh:return{byteLength:4,components:3}}throw new Error(`THREE.TextureUtils: Unknown texture type ${n}.`)}typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("register",{detail:{revision:"187"}}));typeof window<"u"&&(window.__THREE__?qe("WARNING: Multiple instances of Three.js being imported."):window.__THREE__="187");function pp(){let n=null,e=!1,t=null,i=null;function s(r,o){i=n.requestAnimationFrame(s),t(r,o)}return{start:function(){e!==!0&&t!==null&&n!==null&&(i=n.requestAnimationFrame(s),e=!0)},stop:function(){n!==null&&n.cancelAnimationFrame(i),e=!1},setAnimationLoop:function(r){t=r},setContext:function(r){n=r}}}function ag(n){let e=new WeakMap;function t(a,l){let c=a.array,h=a.usage,d=c.byteLength,u=n.createBuffer();n.bindBuffer(l,u),n.bufferData(l,c,h),a.onUploadCallback();let f;if(c instanceof Float32Array)f=n.FLOAT;else if(typeof Float16Array<"u"&&c instanceof Float16Array)f=n.HALF_FLOAT;else if(c instanceof Uint16Array)a.isFloat16BufferAttribute?f=n.HALF_FLOAT:f=n.UNSIGNED_SHORT;else if(c instanceof Int16Array)f=n.SHORT;else if(c instanceof Uint32Array)f=n.UNSIGNED_INT;else if(c instanceof Int32Array)f=n.INT;else if(c instanceof Int8Array)f=n.BYTE;else if(c instanceof Uint8Array)f=n.UNSIGNED_BYTE;else if(c instanceof Uint8ClampedArray)f=n.UNSIGNED_BYTE;else throw new Error("THREE.WebGLAttributes: Unsupported buffer data format: "+c);return{buffer:u,type:f,bytesPerElement:c.BYTES_PER_ELEMENT,version:a.version,size:d}}function i(a,l,c){let h=l.array,d=l.updateRanges;if(n.bindBuffer(c,a),d.length===0)n.bufferSubData(c,0,h);else{d.sort((f,p)=>f.start-p.start);let u=0;for(let f=1;f<d.length;f++){let p=d[u],v=d[f];v.start<=p.start+p.count+1?p.count=Math.max(p.count,v.start+v.count-p.start):(++u,d[u]=v)}d.length=u+1;for(let f=0,p=d.length;f<p;f++){let v=d[f];n.bufferSubData(c,v.start*h.BYTES_PER_ELEMENT,h,v.start,v.count)}l.clearUpdateRanges()}l.onUploadCallback()}function s(a){return a.isInterleavedBufferAttribute&&(a=a.data),e.get(a)}function r(a){a.isInterleavedBufferAttribute&&(a=a.data);let l=e.get(a);l&&(n.deleteBuffer(l.buffer),e.delete(a))}function o(a,l){if(a.isInterleavedBufferAttribute&&(a=a.data),a.isGLBufferAttribute){let h=e.get(a);(!h||h.version<a.version)&&e.set(a,{buffer:a.buffer,type:a.type,bytesPerElement:a.elementSize,version:a.version});return}let c=e.get(a);if(c===void 0)e.set(a,t(a,l));else if(c.version<a.version){if(c.size!==a.array.byteLength)throw new Error("THREE.WebGLAttributes: The size of the buffer attribute's array buffer does not match the original size. Resizing buffer attributes is not supported.");i(c.buffer,a,l),c.version=a.version}}return{get:s,remove:r,update:o}}var lg=`#ifdef USE_ALPHAHASH
	if ( diffuseColor.a < getAlphaHashThreshold( vPosition ) ) discard;
#endif`,cg=`#ifdef USE_ALPHAHASH
	const float ALPHA_HASH_SCALE = 0.05;
	float hash2D( vec2 value ) {
		return fract( 1.0e4 * sin( 17.0 * value.x + 0.1 * value.y ) * ( 0.1 + abs( sin( 13.0 * value.y + value.x ) ) ) );
	}
	float hash3D( vec3 value ) {
		return hash2D( vec2( hash2D( value.xy ), value.z ) );
	}
	float getAlphaHashThreshold( vec3 position ) {
		float maxDeriv = max(
			length( dFdx( position.xyz ) ),
			length( dFdy( position.xyz ) )
		);
		float pixScale = 1.0 / ( ALPHA_HASH_SCALE * maxDeriv );
		vec2 pixScales = vec2(
			exp2( floor( log2( pixScale ) ) ),
			exp2( ceil( log2( pixScale ) ) )
		);
		vec2 alpha = vec2(
			hash3D( floor( pixScales.x * position.xyz ) ),
			hash3D( floor( pixScales.y * position.xyz ) )
		);
		float lerpFactor = fract( log2( pixScale ) );
		float x = ( 1.0 - lerpFactor ) * alpha.x + lerpFactor * alpha.y;
		float a = min( lerpFactor, 1.0 - lerpFactor );
		vec3 cases = vec3(
			x * x / ( 2.0 * a * ( 1.0 - a ) ),
			( x - 0.5 * a ) / ( 1.0 - a ),
			1.0 - ( ( 1.0 - x ) * ( 1.0 - x ) / ( 2.0 * a * ( 1.0 - a ) ) )
		);
		float threshold = ( x < ( 1.0 - a ) )
			? ( ( x < a ) ? cases.x : cases.y )
			: cases.z;
		return clamp( threshold , 1.0e-6, 1.0 );
	}
#endif`,hg=`#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, vAlphaMapUv ).g;
#endif`,ug=`#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,dg=`#ifdef USE_ALPHATEST
	#ifdef ALPHA_TO_COVERAGE
	diffuseColor.a = smoothstep( alphaTest, alphaTest + fwidth( diffuseColor.a ), diffuseColor.a );
	if ( diffuseColor.a == 0.0 ) discard;
	#else
	if ( diffuseColor.a < alphaTest ) discard;
	#endif
#endif`,fg=`#ifdef USE_ALPHATEST
	uniform float alphaTest;
#endif`,pg=`#ifdef USE_AOMAP
	float ambientOcclusion = ( texture2D( aoMap, vAoMapUv ).r - 1.0 ) * aoMapIntensity + 1.0;
	reflectedLight.indirectDiffuse *= ambientOcclusion;
	#if defined( USE_CLEARCOAT ) 
		clearcoatSpecularIndirect *= ambientOcclusion;
	#endif
	#if defined( USE_SHEEN ) 
		sheenSpecularIndirect *= ambientOcclusion;
	#endif
	#if defined( USE_ENVMAP ) && defined( STANDARD )
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		reflectedLight.indirectSpecular *= computeSpecularOcclusion( dotNV, ambientOcclusion, material.roughness );
	#endif
#endif`,mg=`#ifdef USE_AOMAP
	uniform sampler2D aoMap;
	uniform float aoMapIntensity;
#endif`,gg=`#ifdef USE_BATCHING
	#if ! defined( GL_ANGLE_multi_draw )
	#define gl_DrawID _gl_DrawID
	uniform int _gl_DrawID;
	#endif
	uniform highp sampler2D batchingTexture;
	uniform highp usampler2D batchingIdTexture;
	mat4 getBatchingMatrix( const in float i ) {
		int size = textureSize( batchingTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( batchingTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( batchingTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( batchingTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( batchingTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
	float getIndirectIndex( const in int i ) {
		int size = textureSize( batchingIdTexture, 0 ).x;
		int x = i % size;
		int y = i / size;
		return float( texelFetch( batchingIdTexture, ivec2( x, y ), 0 ).r );
	}
#endif
#ifdef USE_BATCHING_COLOR
	uniform sampler2D batchingColorTexture;
	vec4 getBatchingColor( const in float i ) {
		int size = textureSize( batchingColorTexture, 0 ).x;
		int j = int( i );
		int x = j % size;
		int y = j / size;
		return texelFetch( batchingColorTexture, ivec2( x, y ), 0 );
	}
#endif`,xg=`#ifdef USE_BATCHING
	mat4 batchingMatrix = getBatchingMatrix( getIndirectIndex( gl_DrawID ) );
#endif`,vg=`vec3 transformed = vec3( position );
#ifdef USE_ALPHAHASH
	vPosition = vec3( position );
#endif`,_g=`vec3 objectNormal = vec3( normal );
#ifdef USE_TANGENT
	vec3 objectTangent = vec3( tangent.xyz );
#endif`,yg=`float G_BlinnPhong_Implicit( ) {
	return 0.25;
}
float D_BlinnPhong( const in float shininess, const in float dotNH ) {
	return RECIPROCAL_PI * ( shininess * 0.5 + 1.0 ) * pow( dotNH, shininess );
}
vec3 BRDF_BlinnPhong( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in vec3 specularColor, const in float shininess ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( specularColor, 1.0, dotVH );
	float G = G_BlinnPhong_Implicit( );
	float D = D_BlinnPhong( shininess, dotNH );
	return F * ( G * D );
} // validated`,Mg=`#ifdef USE_IRIDESCENCE
	const mat3 XYZ_TO_REC709 = mat3(
		 3.2404542, -0.9692660,  0.0556434,
		-1.5371385,  1.8760108, -0.2040259,
		-0.4985314,  0.0415560,  1.0572252
	);
	vec3 Fresnel0ToIor( vec3 fresnel0 ) {
		vec3 sqrtF0 = sqrt( fresnel0 );
		return ( vec3( 1.0 ) + sqrtF0 ) / ( vec3( 1.0 ) - sqrtF0 );
	}
	vec3 IorToFresnel0( vec3 transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - vec3( incidentIor ) ) / ( transmittedIor + vec3( incidentIor ) ) );
	}
	float IorToFresnel0( float transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - incidentIor ) / ( transmittedIor + incidentIor ));
	}
	vec3 evalSensitivity( float OPD, vec3 shift ) {
		float phase = 2.0 * PI * OPD * 1.0e-9;
		vec3 val = vec3( 5.4856e-13, 4.4201e-13, 5.2481e-13 );
		vec3 pos = vec3( 1.6810e+06, 1.7953e+06, 2.2084e+06 );
		vec3 var = vec3( 4.3278e+09, 9.3046e+09, 6.6121e+09 );
		vec3 xyz = val * sqrt( 2.0 * PI * var ) * cos( pos * phase + shift ) * exp( - pow2( phase ) * var );
		xyz.x += 9.7470e-14 * sqrt( 2.0 * PI * 4.5282e+09 ) * cos( 2.2399e+06 * phase + shift[ 0 ] ) * exp( - 4.5282e+09 * pow2( phase ) );
		xyz /= 1.0685e-7;
		vec3 rgb = XYZ_TO_REC709 * xyz;
		return rgb;
	}
	vec3 evalIridescence( float outsideIOR, float eta2, float cosTheta1, float thinFilmThickness, vec3 baseF0 ) {
		vec3 I;
		float iridescenceIOR = mix( outsideIOR, eta2, smoothstep( 0.0, 0.03, thinFilmThickness ) );
		float sinTheta2Sq = pow2( outsideIOR / iridescenceIOR ) * ( 1.0 - pow2( cosTheta1 ) );
		float cosTheta2Sq = 1.0 - sinTheta2Sq;
		if ( cosTheta2Sq < 0.0 ) {
			return vec3( 1.0 );
		}
		float cosTheta2 = sqrt( cosTheta2Sq );
		float R0 = IorToFresnel0( iridescenceIOR, outsideIOR );
		float R12 = F_Schlick( R0, 1.0, cosTheta1 );
		float T121 = 1.0 - R12;
		float phi12 = 0.0;
		if ( iridescenceIOR < outsideIOR ) phi12 = PI;
		float phi21 = PI - phi12;
		vec3 baseIOR = Fresnel0ToIor( clamp( baseF0, 0.0, 0.9999 ) );		vec3 R1 = IorToFresnel0( baseIOR, iridescenceIOR );
		vec3 R23 = F_Schlick( R1, 1.0, cosTheta2 );
		vec3 phi23 = vec3( 0.0 );
		if ( baseIOR[ 0 ] < iridescenceIOR ) phi23[ 0 ] = PI;
		if ( baseIOR[ 1 ] < iridescenceIOR ) phi23[ 1 ] = PI;
		if ( baseIOR[ 2 ] < iridescenceIOR ) phi23[ 2 ] = PI;
		float OPD = 2.0 * iridescenceIOR * thinFilmThickness * cosTheta2;
		vec3 phi = vec3( phi21 ) + phi23;
		vec3 R123 = clamp( R12 * R23, 1e-5, 0.9999 );
		vec3 r123 = sqrt( R123 );
		vec3 Rs = pow2( T121 ) * R23 / ( vec3( 1.0 ) - R123 );
		vec3 C0 = R12 + Rs;
		I = C0;
		vec3 Cm = Rs - T121;
		for ( int m = 1; m <= 2; ++ m ) {
			Cm *= r123;
			vec3 Sm = 2.0 * evalSensitivity( float( m ) * OPD, float( m ) * phi );
			I += Cm * Sm;
		}
		return max( I, vec3( 0.0 ) );
	}
#endif`,bg=`#ifdef USE_BUMPMAP
	uniform sampler2D bumpMap;
	uniform float bumpScale;
	vec2 dHdxy_fwd() {
		vec2 dSTdx = dFdx( vBumpMapUv );
		vec2 dSTdy = dFdy( vBumpMapUv );
		float Hll = bumpScale * texture2D( bumpMap, vBumpMapUv ).x;
		float dBx = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdx ).x - Hll;
		float dBy = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdy ).x - Hll;
		return vec2( dBx, dBy );
	}
	vec3 perturbNormalArb( vec3 surf_pos, vec3 surf_norm, vec2 dHdxy, float faceDirection ) {
		vec3 vSigmaX = normalize( dFdx( surf_pos.xyz ) );
		vec3 vSigmaY = normalize( dFdy( surf_pos.xyz ) );
		vec3 vN = surf_norm;
		vec3 R1 = cross( vSigmaY, vN );
		vec3 R2 = cross( vN, vSigmaX );
		float fDet = dot( vSigmaX, R1 ) * faceDirection;
		vec3 vGrad = sign( fDet ) * ( dHdxy.x * R1 + dHdxy.y * R2 );
		return normalize( abs( fDet ) * surf_norm - vGrad );
	}
#endif`,Sg=`#if NUM_CLIPPING_PLANES > 0
	vec4 plane;
	#ifdef ALPHA_TO_COVERAGE
		float distanceToPlane, distanceGradient;
		float clipOpacity = 1.0;
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
			distanceGradient = fwidth( distanceToPlane ) / 2.0;
			clipOpacity *= smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			if ( clipOpacity == 0.0 ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			float unionClipOpacity = 1.0;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
				distanceGradient = fwidth( distanceToPlane ) / 2.0;
				unionClipOpacity *= 1.0 - smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			}
			#pragma unroll_loop_end
			clipOpacity *= 1.0 - unionClipOpacity;
		#endif
		diffuseColor.a *= clipOpacity;
		if ( diffuseColor.a == 0.0 ) discard;
	#else
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			if ( dot( vClipPosition, plane.xyz ) > plane.w ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			bool clipped = true;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				clipped = ( dot( vClipPosition, plane.xyz ) > plane.w ) && clipped;
			}
			#pragma unroll_loop_end
			if ( clipped ) discard;
		#endif
	#endif
#endif`,Eg=`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
	uniform vec4 clippingPlanes[ NUM_CLIPPING_PLANES ];
#endif`,wg=`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
#endif`,Tg=`#if NUM_CLIPPING_PLANES > 0
	vClipPosition = - mvPosition.xyz;
#endif`,Ag=`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA )
	diffuseColor *= vColor;
#endif`,Rg=`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA )
	varying vec4 vColor;
#endif`,Cg=`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	varying vec4 vColor;
#endif`,Pg=`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	vColor = vec4( 1.0 );
#endif
#ifdef USE_COLOR_ALPHA
	vColor *= color;
#elif defined( USE_COLOR )
	vColor.rgb *= color;
#endif
#ifdef USE_INSTANCING_COLOR
	vColor.rgb *= instanceColor.rgb;
#endif
#ifdef USE_BATCHING_COLOR
	vColor *= getBatchingColor( getIndirectIndex( gl_DrawID ) );
#endif`,Ig=`#define PI 3.141592653589793
#define PI2 6.283185307179586
#define PI_HALF 1.5707963267948966
#define RECIPROCAL_PI 0.3183098861837907
#define RECIPROCAL_PI2 0.15915494309189535
#define EPSILON 1e-6
#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
#define whiteComplement( a ) ( 1.0 - saturate( a ) )
float pow2( const in float x ) { return x*x; }
vec3 pow2( const in vec3 x ) { return x*x; }
float pow3( const in float x ) { return x*x*x; }
float pow4( const in float x ) { float x2 = x*x; return x2*x2; }
float max3( const in vec3 v ) { return max( max( v.x, v.y ), v.z ); }
float average( const in vec3 v ) { return dot( v, vec3( 0.3333333 ) ); }
highp float rand( const in vec2 uv ) {
	const highp float a = 12.9898, b = 78.233, c = 43758.5453;
	highp float dt = dot( uv.xy, vec2( a,b ) ), sn = mod( dt, PI );
	return fract( sin( sn ) * c );
}
#ifdef HIGH_PRECISION
	float precisionSafeLength( vec3 v ) { return length( v ); }
#else
	float precisionSafeLength( vec3 v ) {
		float maxComponent = max3( abs( v ) );
		return length( v / maxComponent ) * maxComponent;
	}
#endif
struct IncidentLight {
	vec3 color;
	vec3 direction;
	bool visible;
};
struct ReflectedLight {
	vec3 directDiffuse;
	vec3 directSpecular;
	vec3 indirectDiffuse;
	vec3 indirectSpecular;
};
#ifdef USE_ALPHAHASH
	varying vec3 vPosition;
#endif
vec3 transformDirection( in vec3 dir, in mat4 matrix ) {
	return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );
}
#define inverseTransformDirection transformDirectionByInverseViewMatrix
vec3 transformNormalByInverseViewMatrix( in vec3 normal, in mat4 viewMatrix ) {
	return normalize( ( vec4( normal, 0.0 ) * viewMatrix ).xyz );
}
vec3 transformDirectionByInverseViewMatrix( in vec3 dir, in mat4 viewMatrix ) {
	return normalize( ( vec4( dir, 0.0 ) * viewMatrix ).xyz );
}
bool isPerspectiveMatrix( mat4 m ) {
	return m[ 2 ][ 3 ] == - 1.0;
}
vec2 equirectUv( in vec3 dir ) {
	float u = atan( dir.z, dir.x ) * RECIPROCAL_PI2 + 0.5;
	float v = asin( clamp( dir.y, - 1.0, 1.0 ) ) * RECIPROCAL_PI + 0.5;
	return vec2( u, v );
}
vec3 BRDF_Lambert( const in vec3 diffuseColor ) {
	return RECIPROCAL_PI * diffuseColor;
}
vec3 F_Schlick( const in vec3 f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
}
float F_Schlick( const in float f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
} // validated`,Lg=`vec3 transformedNormal = objectNormal;
#ifdef USE_TANGENT
	vec3 transformedTangent = objectTangent;
#endif
#ifdef USE_BATCHING
	mat3 bm = mat3( batchingMatrix );
	transformedNormal /= vec3( dot( bm[ 0 ], bm[ 0 ] ), dot( bm[ 1 ], bm[ 1 ] ), dot( bm[ 2 ], bm[ 2 ] ) );
	transformedNormal = bm * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = bm * transformedTangent;
	#endif
#endif
#ifdef USE_INSTANCING
	mat3 im = mat3( instanceMatrix );
	transformedNormal /= vec3( dot( im[ 0 ], im[ 0 ] ), dot( im[ 1 ], im[ 1 ] ), dot( im[ 2 ], im[ 2 ] ) );
	transformedNormal = im * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = im * transformedTangent;
	#endif
#endif
transformedNormal = normalMatrix * transformedNormal;
#ifdef FLIP_SIDED
	transformedNormal = - transformedNormal;
#endif
#ifdef USE_TANGENT
	transformedTangent = ( modelViewMatrix * vec4( transformedTangent, 0.0 ) ).xyz;
#endif`,Ng=`#ifdef USE_DISPLACEMENTMAP
	uniform sampler2D displacementMap;
	uniform float displacementScale;
	uniform float displacementBias;
#endif`,Dg=`#ifdef USE_DISPLACEMENTMAP
	transformed += normalize( objectNormal ) * ( texture2D( displacementMap, vDisplacementMapUv ).x * displacementScale + displacementBias );
#endif`,Fg=`#ifdef USE_EMISSIVEMAP
	vec4 emissiveColor = texture2D( emissiveMap, vEmissiveMapUv );
	#ifdef DECODE_VIDEO_TEXTURE_EMISSIVE
		emissiveColor = sRGBTransferEOTF( emissiveColor );
	#endif
	totalEmissiveRadiance *= emissiveColor.rgb;
#endif`,Ug=`#ifdef USE_EMISSIVEMAP
	uniform sampler2D emissiveMap;
#endif`,Og="gl_FragColor = linearToOutputTexel( gl_FragColor );",Bg=`vec4 LinearTransferOETF( in vec4 value ) {
	return value;
}
vec4 sRGBTransferEOTF( in vec4 value ) {
	return vec4( mix( pow( value.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), value.rgb * 0.0773993808, vec3( lessThanEqual( value.rgb, vec3( 0.04045 ) ) ) ), value.a );
}
vec4 sRGBTransferOETF( in vec4 value ) {
	return vec4( mix( pow( value.rgb, vec3( 0.41666 ) ) * 1.055 - vec3( 0.055 ), value.rgb * 12.92, vec3( lessThanEqual( value.rgb, vec3( 0.0031308 ) ) ) ), value.a );
}`,kg=`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vec3 cameraToFrag;
		if ( isOrthographic ) {
			cameraToFrag = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToFrag = normalize( vWorldPosition - cameraPosition );
		}
		vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vec3 reflectVec = reflect( cameraToFrag, worldNormal );
		#else
			vec3 reflectVec = refract( cameraToFrag, worldNormal, refractionRatio );
		#endif
	#else
		vec3 reflectVec = vReflect;
	#endif
	#ifdef ENVMAP_TYPE_CUBE
		vec4 envColor = textureCube( envMap, envMapRotation * reflectVec );
		#ifdef ENVMAP_BLENDING_MULTIPLY
			outgoingLight = mix( outgoingLight, outgoingLight * envColor.xyz, specularStrength * reflectivity );
		#elif defined( ENVMAP_BLENDING_MIX )
			outgoingLight = mix( outgoingLight, envColor.xyz, specularStrength * reflectivity );
		#elif defined( ENVMAP_BLENDING_ADD )
			outgoingLight += envColor.xyz * specularStrength * reflectivity;
		#endif
	#endif
#endif`,zg=`#ifdef USE_ENVMAP
	uniform float envMapIntensity;
	uniform mat3 envMapRotation;
	uniform samplerCube envMap;
	#ifdef ENVMAP_TYPE_PMREM
		float roughnessToMip( const in float roughness ) {
			float r = clamp( roughness, 0.0, 1.0 );
			return ENVMAP_MAX_LOD * r * ( 2.0 - r );
		}
	#endif
#endif`,Hg=`#ifdef USE_ENVMAP
	uniform float reflectivity;
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		varying vec3 vWorldPosition;
		uniform float refractionRatio;
	#else
		varying vec3 vReflect;
	#endif
#endif`,Vg=`#ifdef USE_ENVMAP
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		
		varying vec3 vWorldPosition;
	#else
		varying vec3 vReflect;
		uniform float refractionRatio;
	#endif
#endif`,Gg=`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vWorldPosition = worldPosition.xyz;
	#else
		vec3 cameraToVertex;
		if ( isOrthographic ) {
			cameraToVertex = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToVertex = normalize( worldPosition.xyz - cameraPosition );
		}
		vec3 worldNormal = transformNormalByInverseViewMatrix( transformedNormal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vReflect = reflect( cameraToVertex, worldNormal );
		#else
			vReflect = refract( cameraToVertex, worldNormal, refractionRatio );
		#endif
	#endif
#endif`,Wg=`#ifdef USE_FOG
	vFogDepth = - mvPosition.z;
#endif`,Xg=`#ifdef USE_FOG
	varying float vFogDepth;
#endif`,qg=`#ifdef USE_FOG
	#ifdef FOG_EXP2
		float fogFactor = 1.0 - exp( - fogDensity * fogDensity * vFogDepth * vFogDepth );
	#else
		float fogFactor = smoothstep( fogNear, fogFar, vFogDepth );
	#endif
	gl_FragColor.rgb = mix( gl_FragColor.rgb, fogColor, fogFactor );
#endif`,Yg=`#ifdef USE_FOG
	uniform vec3 fogColor;
	varying float vFogDepth;
	#ifdef FOG_EXP2
		uniform float fogDensity;
	#else
		uniform float fogNear;
		uniform float fogFar;
	#endif
#endif`,Jg=`#ifdef USE_GRADIENTMAP
	uniform sampler2D gradientMap;
#endif
vec3 getGradientIrradiance( vec3 normal, vec3 lightDirection ) {
	float dotNL = dot( normal, lightDirection );
	vec2 coord = vec2( dotNL * 0.5 + 0.5, 0.0 );
	#ifdef USE_GRADIENTMAP
		return vec3( texture2D( gradientMap, coord ).r );
	#else
		vec2 fw = fwidth( coord ) * 0.5;
		return mix( vec3( 0.7 ), vec3( 1.0 ), smoothstep( 0.7 - fw.x, 0.7 + fw.x, coord.x ) );
	#endif
}`,$g=`#ifdef USE_LIGHTMAP
	uniform sampler2D lightMap;
	uniform float lightMapIntensity;
#endif`,Zg=`LambertMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularStrength = specularStrength;`,jg=`varying vec3 vViewPosition;
struct LambertMaterial {
	vec3 diffuseColor;
	float specularStrength;
};
void RE_Direct_Lambert( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Lambert( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Lambert
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Lambert`,Kg=`uniform bool receiveShadow;
uniform vec3 ambientLightColor;
#if defined( USE_LIGHT_PROBES )
	uniform vec3 lightProbe[ 9 ];
#endif
vec3 shGetIrradianceAt( in vec3 normal, in vec3 shCoefficients[ 9 ] ) {
	float x = normal.x, y = normal.y, z = normal.z;
	vec3 result = shCoefficients[ 0 ] * 0.886227;
	result += shCoefficients[ 1 ] * 2.0 * 0.511664 * y;
	result += shCoefficients[ 2 ] * 2.0 * 0.511664 * z;
	result += shCoefficients[ 3 ] * 2.0 * 0.511664 * x;
	result += shCoefficients[ 4 ] * 2.0 * 0.429043 * x * y;
	result += shCoefficients[ 5 ] * 2.0 * 0.429043 * y * z;
	result += shCoefficients[ 6 ] * ( 0.743125 * z * z - 0.247708 );
	result += shCoefficients[ 7 ] * 2.0 * 0.429043 * x * z;
	result += shCoefficients[ 8 ] * 0.429043 * ( x * x - y * y );
	return result;
}
vec3 getLightProbeIrradiance( const in vec3 lightProbe[ 9 ], const in vec3 normal ) {
	vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );
	vec3 irradiance = shGetIrradianceAt( worldNormal, lightProbe );
	return irradiance;
}
vec3 getAmbientLightIrradiance( const in vec3 ambientLightColor ) {
	vec3 irradiance = ambientLightColor;
	return irradiance;
}
float getDistanceAttenuation( const in float lightDistance, const in float cutoffDistance, const in float decayExponent ) {
	float distanceFalloff = 1.0 / max( pow( lightDistance, decayExponent ), 0.01 );
	if ( cutoffDistance > 0.0 ) {
		distanceFalloff *= pow2( saturate( 1.0 - pow4( lightDistance / cutoffDistance ) ) );
	}
	return distanceFalloff;
}
float getSpotAttenuation( const in float coneCosine, const in float penumbraCosine, const in float angleCosine ) {
	return smoothstep( coneCosine, penumbraCosine, angleCosine );
}
#if NUM_SUN_LIGHTS > 0
	struct SunLight {
		vec3 direction;
		vec3 color;
	};
	uniform SunLight sunLights[ NUM_SUN_LIGHTS ];
	void getSunLightInfo( const in SunLight sunLight, out IncidentLight light ) {
		light.color = sunLight.color;
		light.direction = sunLight.direction;
		light.visible = true;
	}
#endif
#if NUM_DIR_LIGHTS > 0
	struct DirectionalLight {
		vec3 direction;
		vec3 color;
	};
	uniform DirectionalLight directionalLights[ NUM_DIR_LIGHTS ];
	void getDirectionalLightInfo( const in DirectionalLight directionalLight, out IncidentLight light ) {
		light.color = directionalLight.color;
		light.direction = directionalLight.direction;
		light.visible = true;
	}
#endif
#if NUM_POINT_LIGHTS > 0
	struct PointLight {
		vec3 position;
		vec3 color;
		float distance;
		float decay;
	};
	uniform PointLight pointLights[ NUM_POINT_LIGHTS ];
	void getPointLightInfo( const in PointLight pointLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = pointLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float lightDistance = length( lVector );
		light.color = pointLight.color;
		light.color *= getDistanceAttenuation( lightDistance, pointLight.distance, pointLight.decay );
		light.visible = ( light.color != vec3( 0.0 ) );
	}
#endif
#if NUM_SPOT_LIGHTS > 0
	struct SpotLight {
		vec3 position;
		vec3 direction;
		vec3 color;
		float distance;
		float decay;
		float coneCos;
		float penumbraCos;
	};
	uniform SpotLight spotLights[ NUM_SPOT_LIGHTS ];
	void getSpotLightInfo( const in SpotLight spotLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = spotLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float angleCos = dot( light.direction, spotLight.direction );
		float spotAttenuation = getSpotAttenuation( spotLight.coneCos, spotLight.penumbraCos, angleCos );
		if ( spotAttenuation > 0.0 ) {
			float lightDistance = length( lVector );
			light.color = spotLight.color * spotAttenuation;
			light.color *= getDistanceAttenuation( lightDistance, spotLight.distance, spotLight.decay );
			light.visible = ( light.color != vec3( 0.0 ) );
		} else {
			light.color = vec3( 0.0 );
			light.visible = false;
		}
	}
#endif
#if NUM_RECT_AREA_LIGHTS > 0
	struct RectAreaLight {
		vec3 color;
		vec3 position;
		vec3 halfWidth;
		vec3 halfHeight;
	};
	uniform sampler2D ltc_1;	uniform sampler2D ltc_2;
	uniform RectAreaLight rectAreaLights[ NUM_RECT_AREA_LIGHTS ];
#endif
#if NUM_HEMI_LIGHTS > 0
	struct HemisphereLight {
		vec3 direction;
		vec3 skyColor;
		vec3 groundColor;
	};
	uniform HemisphereLight hemisphereLights[ NUM_HEMI_LIGHTS ];
	vec3 getHemisphereLightIrradiance( const in HemisphereLight hemiLight, const in vec3 normal ) {
		float dotNL = dot( normal, hemiLight.direction );
		float hemiDiffuseWeight = 0.5 * dotNL + 0.5;
		vec3 irradiance = mix( hemiLight.groundColor, hemiLight.skyColor, hemiDiffuseWeight );
		return irradiance;
	}
#endif
#include <lightprobes_pars_fragment>`,Qg=`#ifdef USE_ENVMAP
	vec3 getIBLIrradiance( const in vec3 normal ) {
		#ifdef ENVMAP_TYPE_PMREM
			vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );
			vec4 envMapColor = textureLod( envMap, envMapRotation * worldNormal, ENVMAP_MAX_LOD );
			return PI * envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	vec3 getIBLRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) {
		#ifdef ENVMAP_TYPE_PMREM
			vec3 reflectVec = reflect( - viewDir, normal );
			reflectVec = normalize( mix( reflectVec, normal, pow4( roughness ) ) );
			reflectVec = transformDirectionByInverseViewMatrix( reflectVec, viewMatrix );
			vec4 envMapColor = textureLod( envMap, envMapRotation * reflectVec, roughnessToMip( roughness ) );
			return envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	#ifdef USE_RETROREFLECTION
		vec3 getIBLRetroRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) {
			#ifdef ENVMAP_TYPE_PMREM
				vec3 retroVec = normalize( mix( viewDir, normal, pow4( roughness ) ) );
				retroVec = transformDirectionByInverseViewMatrix( retroVec, viewMatrix );
				vec4 envMapColor = textureLod( envMap, envMapRotation * retroVec, roughnessToMip( roughness ) );
				return envMapColor.rgb * envMapIntensity;
			#else
				return vec3( 0.0 );
			#endif
		}
	#endif
	#ifdef USE_ANISOTROPY
		vec3 getIBLAnisotropyRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
			#ifdef ENVMAP_TYPE_PMREM
				vec3 bentNormal = cross( bitangent, viewDir );
				bentNormal = normalize( cross( bentNormal, bitangent ) );
				bentNormal = normalize( mix( bentNormal, normal, pow2( pow2( 1.0 - anisotropy * ( 1.0 - roughness ) ) ) ) );
				return getIBLRadiance( viewDir, bentNormal, roughness );
			#else
				return vec3( 0.0 );
			#endif
		}
		#ifdef USE_RETROREFLECTION
			vec3 getIBLAnisotropyRetroRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
				#ifdef ENVMAP_TYPE_PMREM
					vec3 bentNormal = cross( bitangent, viewDir );
					bentNormal = normalize( cross( bentNormal, bitangent ) );
					bentNormal = normalize( mix( bentNormal, normal, pow2( pow2( 1.0 - anisotropy * ( 1.0 - roughness ) ) ) ) );
					return getIBLRetroRadiance( viewDir, bentNormal, roughness );
				#else
					return vec3( 0.0 );
				#endif
			}
		#endif
	#endif
#endif`,ex=`ToonMaterial material;
material.diffuseColor = diffuseColor.rgb;`,tx=`varying vec3 vViewPosition;
struct ToonMaterial {
	vec3 diffuseColor;
};
void RE_Direct_Toon( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	vec3 irradiance = getGradientIrradiance( geometryNormal, directLight.direction ) * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Toon( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Toon
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Toon`,nx=`BlinnPhongMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularColor = specular;
material.specularShininess = shininess;
material.specularStrength = specularStrength;`,ix=`varying vec3 vViewPosition;
struct BlinnPhongMaterial {
	vec3 diffuseColor;
	vec3 specularColor;
	float specularShininess;
	float specularStrength;
};
void RE_Direct_BlinnPhong( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
	reflectedLight.directSpecular += irradiance * BRDF_BlinnPhong( directLight.direction, geometryViewDir, geometryNormal, material.specularColor, material.specularShininess ) * material.specularStrength;
}
void RE_IndirectDiffuse_BlinnPhong( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_BlinnPhong
#define RE_IndirectDiffuse		RE_IndirectDiffuse_BlinnPhong`,sx=`PhysicalMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.diffuseContribution = diffuseColor.rgb * ( 1.0 - metalnessFactor );
material.metalness = metalnessFactor;
vec3 dxy = max( abs( dFdx( nonPerturbedNormal ) ), abs( dFdy( nonPerturbedNormal ) ) );
float geometryRoughness = max( max( dxy.x, dxy.y ), dxy.z );
material.roughness = max( roughnessFactor, 0.045 );
material.roughness += geometryRoughness;
material.roughness = min( material.roughness, 1.0 );
#ifdef USE_DIFFUSE_ROUGHNESS
	float diffuseRoughnessFactor = diffuseRoughness;
	#ifdef USE_DIFFUSE_ROUGHNESSMAP
		diffuseRoughnessFactor *= texture2D( diffuseRoughnessMap, vDiffuseRoughnessMapUv ).r;
	#endif
	material.diffuseRoughness = saturate( diffuseRoughnessFactor );
#endif
#ifdef IOR
	material.ior = ior;
	#ifdef USE_SPECULAR
		float specularIntensityFactor = specularIntensity;
		vec3 specularColorFactor = specularColor;
		#ifdef USE_SPECULAR_COLORMAP
			specularColorFactor *= texture2D( specularColorMap, vSpecularColorMapUv ).rgb;
		#endif
		#ifdef USE_SPECULAR_INTENSITYMAP
			specularIntensityFactor *= texture2D( specularIntensityMap, vSpecularIntensityMapUv ).a;
		#endif
		material.specularF90 = mix( specularIntensityFactor, 1.0, metalnessFactor );
	#else
		float specularIntensityFactor = 1.0;
		vec3 specularColorFactor = vec3( 1.0 );
		material.specularF90 = 1.0;
	#endif
	material.specularColor = min( pow2( ( material.ior - 1.0 ) / ( material.ior + 1.0 ) ) * specularColorFactor, vec3( 1.0 ) ) * specularIntensityFactor;
	material.specularColorBlended = mix( material.specularColor, diffuseColor.rgb, metalnessFactor );
#else
	material.specularColor = vec3( 0.04 );
	material.specularColorBlended = mix( material.specularColor, diffuseColor.rgb, metalnessFactor );
	material.specularF90 = 1.0;
#endif
#ifdef USE_CLEARCOAT
	material.clearcoat = clearcoat;
	material.clearcoatRoughness = clearcoatRoughness;
	material.clearcoatF0 = vec3( 0.04 );
	material.clearcoatF90 = 1.0;
	#ifdef USE_CLEARCOATMAP
		material.clearcoat *= texture2D( clearcoatMap, vClearcoatMapUv ).x;
	#endif
	#ifdef USE_CLEARCOAT_ROUGHNESSMAP
		material.clearcoatRoughness *= texture2D( clearcoatRoughnessMap, vClearcoatRoughnessMapUv ).y;
	#endif
	material.clearcoat = saturate( material.clearcoat );	material.clearcoatRoughness = max( material.clearcoatRoughness, 0.045 );
	material.clearcoatRoughness += geometryRoughness;
	material.clearcoatRoughness = min( material.clearcoatRoughness, 1.0 );
#endif
#ifdef USE_DISPERSION
	material.dispersion = dispersion;
#endif
#ifdef USE_RETROREFLECTION
	material.retroreflectivity = retroreflectivity;
#endif
#ifdef USE_IRIDESCENCE
	material.iridescence = iridescence;
	material.iridescenceIOR = iridescenceIOR;
	#ifdef USE_IRIDESCENCEMAP
		material.iridescence *= texture2D( iridescenceMap, vIridescenceMapUv ).r;
	#endif
	#ifdef USE_IRIDESCENCE_THICKNESSMAP
		material.iridescenceThickness = (iridescenceThicknessMaximum - iridescenceThicknessMinimum) * texture2D( iridescenceThicknessMap, vIridescenceThicknessMapUv ).g + iridescenceThicknessMinimum;
	#else
		material.iridescenceThickness = iridescenceThicknessMaximum;
	#endif
#endif
#ifdef USE_SHEEN
	material.sheenColor = sheenColor;
	#ifdef USE_SHEEN_COLORMAP
		material.sheenColor *= texture2D( sheenColorMap, vSheenColorMapUv ).rgb;
	#endif
	material.sheenRoughness = clamp( sheenRoughness, 0.0001, 1.0 );
	#ifdef USE_SHEEN_ROUGHNESSMAP
		material.sheenRoughness *= texture2D( sheenRoughnessMap, vSheenRoughnessMapUv ).a;
	#endif
#endif
#ifdef USE_ANISOTROPY
	#ifdef USE_ANISOTROPYMAP
		mat2 anisotropyMat = mat2( anisotropyVector.x, anisotropyVector.y, - anisotropyVector.y, anisotropyVector.x );
		vec3 anisotropyPolar = texture2D( anisotropyMap, vAnisotropyMapUv ).rgb;
		vec2 anisotropyV = anisotropyMat * normalize( 2.0 * anisotropyPolar.rg - vec2( 1.0 ) ) * anisotropyPolar.b;
	#else
		vec2 anisotropyV = anisotropyVector;
	#endif
	material.anisotropy = length( anisotropyV );
	if( material.anisotropy == 0.0 ) {
		anisotropyV = vec2( 1.0, 0.0 );
	} else {
		anisotropyV /= material.anisotropy;
		material.anisotropy = saturate( material.anisotropy );
	}
	material.alphaT = mix( pow2( material.roughness ), 1.0, pow2( material.anisotropy ) );
	material.anisotropyT = tbn[ 0 ] * anisotropyV.x + tbn[ 1 ] * anisotropyV.y;
	material.anisotropyB = tbn[ 1 ] * anisotropyV.x - tbn[ 0 ] * anisotropyV.y;
#endif`,rx=`uniform sampler2D dfgLUT;
struct PhysicalMaterial {
	vec3 diffuseColor;
	vec3 diffuseContribution;
	vec3 specularColor;
	vec3 specularColorBlended;
	float roughness;
	float metalness;
	float specularF90;
	float dispersion;
	vec2 dfg;
	vec3 multiScatteringCompensation;
	#ifdef USE_DIFFUSE_ROUGHNESS
		float diffuseRoughness;
	#endif
	#ifdef USE_RETROREFLECTION
		float retroreflectivity;
	#endif
	#ifdef USE_CLEARCOAT
		float clearcoat;
		float clearcoatRoughness;
		vec3 clearcoatF0;
		float clearcoatF90;
	#endif
	#ifdef USE_IRIDESCENCE
		float iridescence;
		float iridescenceIOR;
		float iridescenceThickness;
		vec3 iridescenceFresnel;
		vec3 iridescenceF0Dielectric;
		vec3 iridescenceF0Metallic;
	#endif
	#ifdef USE_SHEEN
		vec3 sheenColor;
		float sheenRoughness;
	#endif
	#ifdef IOR
		float ior;
	#endif
	#ifdef USE_TRANSMISSION
		float transmission;
		float transmissionAlpha;
		float thickness;
		float attenuationDistance;
		vec3 attenuationColor;
	#endif
	#ifdef USE_ANISOTROPY
		float anisotropy;
		float alphaT;
		vec3 anisotropyT;
		vec3 anisotropyB;
	#endif
};
vec3 clearcoatSpecularDirect = vec3( 0.0 );
vec3 clearcoatSpecularIndirect = vec3( 0.0 );
vec3 sheenSpecularDirect = vec3( 0.0 );
vec3 sheenSpecularIndirect = vec3(0.0 );
vec3 Schlick_to_F0( const in vec3 f, const in float f90, const in float dotVH ) {
    float x = clamp( 1.0 - dotVH, 0.0, 1.0 );
    float x2 = x * x;
    float x5 = clamp( x * x2 * x2, 0.0, 0.9999 );
    return ( f - vec3( f90 ) * x5 ) / ( 1.0 - x5 );
}
#ifdef USE_DIFFUSE_ROUGHNESS
	const float EON_EPSILON = 1e-7;
	float FON_DirectionalAlbedo( const in float mu, const in float roughness, const in float A ) {
		float muComp = 1.0 - mu;
		float gOverPi = muComp * ( 0.0571085289 + muComp * ( 0.491881867 + muComp * ( - 0.332181442 + muComp * 0.0714429953 ) ) );
		return A * ( 1.0 + roughness * gOverPi );
	}
	vec3 BRDF_EON( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in vec3 diffuseColor, const in float roughness ) {
		vec3 rho = saturate( diffuseColor );
		if ( roughness <= EON_EPSILON ) return BRDF_Lambert( rho );
		float dotNL = saturate( dot( normal, lightDir ) );
		float dotNV = saturate( dot( normal, viewDir ) );
		float s = dot( lightDir, viewDir ) - dotNL * dotNV;
		float sOverT = ( s > 0.0 ) ? s / max( max( dotNL, dotNV ), EON_EPSILON ) : s;
		float A = 1.0 / ( 1.0 + ( 0.5 - 2.0 / ( 3.0 * PI ) ) * roughness );
		vec3 singleScatter = rho * RECIPROCAL_PI * A * ( 1.0 + roughness * sOverT );
		float averageAlbedo = A * ( 1.0 + ( 2.0 / 3.0 - 28.0 / ( 15.0 * PI ) ) * roughness );
		float albedoV = FON_DirectionalAlbedo( dotNV, roughness, A );
		float albedoL = FON_DirectionalAlbedo( dotNL, roughness, A );
		vec3 rhoMultiScatter = rho * rho * averageAlbedo / max( vec3( EON_EPSILON ), vec3( 1.0 ) - rho * ( 1.0 - averageAlbedo ) );
		vec3 multiScatter = rhoMultiScatter * RECIPROCAL_PI
			* max( EON_EPSILON, 1.0 - albedoV )
			* max( EON_EPSILON, 1.0 - albedoL )
			/ max( EON_EPSILON, 1.0 - averageAlbedo );
		return singleScatter + multiScatter;
	}
	vec3 EON_DirectionalAlbedo( const in vec3 diffuseColor, const in float roughness, const in float dotNV ) {
		vec3 rho = saturate( diffuseColor );
		if ( roughness <= EON_EPSILON ) return rho;
		float A = 1.0 / ( 1.0 + ( 0.5 - 2.0 / ( 3.0 * PI ) ) * roughness );
		float directionalAlbedo = FON_DirectionalAlbedo( dotNV, roughness, A );
		float averageAlbedo = A * ( 1.0 + ( 2.0 / 3.0 - 28.0 / ( 15.0 * PI ) ) * roughness );
		vec3 rhoMultiScatter = rho * rho * averageAlbedo / max( vec3( EON_EPSILON ), vec3( 1.0 ) - rho * ( 1.0 - averageAlbedo ) );
		return rho * directionalAlbedo + rhoMultiScatter * ( 1.0 - directionalAlbedo );
	}
#endif
float V_GGX_SmithCorrelated( const in float alpha, const in float dotNL, const in float dotNV ) {
	float a2 = pow2( alpha );
	float gv = dotNL * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNV ) );
	float gl = dotNV * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNL ) );
	return 0.5 / max( gv + gl, EPSILON );
}
float D_GGX( const in float alpha, const in float dotNH ) {
	float a2 = pow2( alpha );
	float denom = pow2( dotNH ) * ( a2 - 1.0 ) + 1.0;
	return RECIPROCAL_PI * a2 / pow2( denom );
}
#ifdef USE_ANISOTROPY
	float V_GGX_SmithCorrelated_Anisotropic( const in float alphaT, const in float alphaB, const in float dotTV, const in float dotBV, const in float dotTL, const in float dotBL, const in float dotNV, const in float dotNL ) {
		float gv = dotNL * length( vec3( alphaT * dotTV, alphaB * dotBV, dotNV ) );
		float gl = dotNV * length( vec3( alphaT * dotTL, alphaB * dotBL, dotNL ) );
		return 0.5 / max( gv + gl, EPSILON );
	}
	float D_GGX_Anisotropic( const in float alphaT, const in float alphaB, const in float dotNH, const in float dotTH, const in float dotBH ) {
		float a2 = alphaT * alphaB;
		highp vec3 v = vec3( alphaB * dotTH, alphaT * dotBH, a2 * dotNH );
		highp float v2 = dot( v, v );
		float w2 = a2 / v2;
		return RECIPROCAL_PI * a2 * pow2 ( w2 );
	}
#endif
#ifdef USE_CLEARCOAT
	vec3 BRDF_GGX_Clearcoat( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material) {
		vec3 f0 = material.clearcoatF0;
		float f90 = material.clearcoatF90;
		float roughness = max( material.clearcoatRoughness, 0.045 );
		float alpha = pow2( roughness );
		vec3 halfDir = normalize( lightDir + viewDir );
		float dotNL = saturate( dot( normal, lightDir ) );
		float dotNV = saturate( dot( normal, viewDir ) );
		float dotNH = saturate( dot( normal, halfDir ) );
		float dotVH = saturate( dot( viewDir, halfDir ) );
		vec3 F = F_Schlick( f0, f90, dotVH );
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
		return F * ( V * D );
	}
#endif
vec3 BRDF_GGX( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material ) {
	vec3 f0 = material.specularColorBlended;
	float f90 = material.specularF90;
	float roughness = max( material.roughness, 0.045 );
	float alpha = pow2( roughness );
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( f0, f90, dotVH );
	#ifdef USE_IRIDESCENCE
		F = mix( F, material.iridescenceFresnel, material.iridescence );
	#endif
	#ifdef USE_ANISOTROPY
		float dotTL = dot( material.anisotropyT, lightDir );
		float dotTV = dot( material.anisotropyT, viewDir );
		float dotTH = dot( material.anisotropyT, halfDir );
		float dotBL = dot( material.anisotropyB, lightDir );
		float dotBV = dot( material.anisotropyB, viewDir );
		float dotBH = dot( material.anisotropyB, halfDir );
		float alphaT = max( material.alphaT, alpha );
		float V = V_GGX_SmithCorrelated_Anisotropic( alphaT, alpha, dotTV, dotBV, dotTL, dotBL, dotNV, dotNL );
		float D = D_GGX_Anisotropic( alphaT, alpha, dotNH, dotTH, dotBH );
	#else
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
	#endif
	return F * ( V * D );
}
vec2 LTC_Uv( const in vec3 N, const in vec3 V, const in float roughness ) {
	const float LUT_SIZE = 64.0;
	const float LUT_SCALE = ( LUT_SIZE - 1.0 ) / LUT_SIZE;
	const float LUT_BIAS = 0.5 / LUT_SIZE;
	float dotNV = saturate( dot( N, V ) );
	vec2 uv = vec2( roughness, sqrt( 1.0 - dotNV ) );
	uv = uv * LUT_SCALE + LUT_BIAS;
	return uv;
}
float LTC_ClippedSphereFormFactor( const in vec3 f ) {
	float l = length( f );
	return max( ( l * l + f.z ) / ( l + 1.0 ), 0.0 );
}
vec3 LTC_EdgeVectorFormFactor( const in vec3 v1, const in vec3 v2 ) {
	float x = dot( v1, v2 );
	float y = abs( x );
	float a = 0.8543985 + ( 0.4965155 + 0.0145206 * y ) * y;
	float b = 3.4175940 + ( 4.1616724 + y ) * y;
	float v = a / b;
	float theta_sintheta = ( x > 0.0 ) ? v : 0.5 * inversesqrt( max( 1.0 - x * x, 1e-7 ) ) - v;
	return cross( v1, v2 ) * theta_sintheta;
}
vec3 LTC_Evaluate( const in vec3 N, const in vec3 V, const in vec3 P, const in mat3 mInv, const in vec3 rectCoords[ 4 ] ) {
	vec3 v1 = rectCoords[ 1 ] - rectCoords[ 0 ];
	vec3 v2 = rectCoords[ 3 ] - rectCoords[ 0 ];
	vec3 lightNormal = cross( v1, v2 );
	if( dot( lightNormal, P - rectCoords[ 0 ] ) < 0.0 ) return vec3( 0.0 );
	vec3 T1, T2;
	T1 = normalize( V - N * dot( V, N ) );
	T2 = - cross( N, T1 );
	mat3 mat = mInv * transpose( mat3( T1, T2, N ) );
	vec3 coords[ 4 ];
	coords[ 0 ] = mat * ( rectCoords[ 0 ] - P );
	coords[ 1 ] = mat * ( rectCoords[ 1 ] - P );
	coords[ 2 ] = mat * ( rectCoords[ 2 ] - P );
	coords[ 3 ] = mat * ( rectCoords[ 3 ] - P );
	coords[ 0 ] = normalize( coords[ 0 ] );
	coords[ 1 ] = normalize( coords[ 1 ] );
	coords[ 2 ] = normalize( coords[ 2 ] );
	coords[ 3 ] = normalize( coords[ 3 ] );
	vec3 vectorFormFactor = vec3( 0.0 );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 0 ], coords[ 1 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 1 ], coords[ 2 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 2 ], coords[ 3 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 3 ], coords[ 0 ] );
	float result = LTC_ClippedSphereFormFactor( vectorFormFactor );
	return vec3( result );
}
#if defined( USE_SHEEN )
float D_Charlie( float roughness, float dotNH ) {
	float alpha = pow2( roughness );
	float invAlpha = 1.0 / alpha;
	float cos2h = dotNH * dotNH;
	float sin2h = max( 1.0 - cos2h, 0.0078125 );
	return ( 2.0 + invAlpha ) * pow( sin2h, invAlpha * 0.5 ) / ( 2.0 * PI );
}
float V_Neubelt( float dotNV, float dotNL ) {
	return saturate( 1.0 / ( 4.0 * ( dotNL + dotNV - dotNL * dotNV ) ) );
}
vec3 BRDF_Sheen( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, vec3 sheenColor, const in float sheenRoughness ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float D = D_Charlie( sheenRoughness, dotNH );
	float V = V_Neubelt( dotNV, dotNL );
	return sheenColor * ( D * V );
}
#endif
float IBLSheenBRDF( const in vec3 normal, const in vec3 viewDir, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	float r2 = roughness * roughness;
	float rInv = 1.0 / ( roughness + 0.1 );
	float a = -1.9362 + 1.0678 * roughness + 0.4573 * r2 - 0.8469 * rInv;
	float b = -0.6014 + 0.5538 * roughness - 0.4670 * r2 - 0.1255 * rInv;
	float DG = exp( a * dotNV + b );
	return saturate( DG );
}
vec3 EnvironmentBRDF( const in vec3 normal, const in vec3 viewDir, const in vec3 specularColor, const in float specularF90, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	vec2 fab = texture2D( dfgLUT, vec2( roughness, dotNV ) ).rg;
	return specularColor * fab.x + specularF90 * fab.y;
}
#ifdef USE_IRIDESCENCE
void computeMultiscatteringIridescence( const in vec2 fab, const in vec3 specularColor, const in float specularF90, const in float iridescence, const in vec3 iridescenceF0, inout vec3 singleScatter, inout vec3 multiScatter ) {
#else
void computeMultiscattering( const in vec2 fab, const in vec3 specularColor, const in float specularF90, inout vec3 singleScatter, inout vec3 multiScatter ) {
#endif
	#ifdef USE_IRIDESCENCE
		vec3 Fr = mix( specularColor, iridescenceF0, iridescence );
	#else
		vec3 Fr = specularColor;
	#endif
	vec3 FssEss = Fr * fab.x + specularF90 * fab.y;
	float Ess = fab.x + fab.y;
	float Ems = 1.0 - Ess;
	vec3 Favg = Fr + ( 1.0 - Fr ) * 0.047619;	vec3 Fms = FssEss * Favg / ( 1.0 - Ems * Favg );
	singleScatter += FssEss;
	multiScatter += Fms * Ems;
}
#if NUM_RECT_AREA_LIGHTS > 0
	void RE_Direct_RectArea_Physical( const in RectAreaLight rectAreaLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
		vec3 normal = geometryNormal;
		vec3 viewDir = geometryViewDir;
		vec3 position = geometryPosition;
		vec3 lightPos = rectAreaLight.position;
		vec3 halfWidth = rectAreaLight.halfWidth;
		vec3 halfHeight = rectAreaLight.halfHeight;
		vec3 lightColor = rectAreaLight.color;
		float roughness = material.roughness;
		vec3 rectCoords[ 4 ];
		rectCoords[ 0 ] = lightPos + halfWidth - halfHeight;		rectCoords[ 1 ] = lightPos - halfWidth - halfHeight;
		rectCoords[ 2 ] = lightPos - halfWidth + halfHeight;
		rectCoords[ 3 ] = lightPos + halfWidth + halfHeight;
		vec2 uv = LTC_Uv( normal, viewDir, roughness );
		vec4 t1 = texture2D( ltc_1, uv );
		vec4 t2 = texture2D( ltc_2, uv );
		mat3 mInv = mat3(
			vec3( t1.x, 0, t1.y ),
			vec3(    0, 1,    0 ),
			vec3( t1.z, 0, t1.w )
		);
		vec3 fresnel = ( material.specularColorBlended * t2.x + ( material.specularF90 - material.specularColorBlended ) * t2.y );
		reflectedLight.directSpecular += lightColor * fresnel * LTC_Evaluate( normal, viewDir, position, mInv, rectCoords );
		reflectedLight.directDiffuse += lightColor * material.diffuseContribution * LTC_Evaluate( normal, viewDir, position, mat3( 1.0 ), rectCoords );
		#ifdef USE_CLEARCOAT
			vec3 Ncc = geometryClearcoatNormal;
			vec2 uvClearcoat = LTC_Uv( Ncc, viewDir, material.clearcoatRoughness );
			vec4 t1Clearcoat = texture2D( ltc_1, uvClearcoat );
			vec4 t2Clearcoat = texture2D( ltc_2, uvClearcoat );
			mat3 mInvClearcoat = mat3(
				vec3( t1Clearcoat.x, 0, t1Clearcoat.y ),
				vec3(             0, 1,             0 ),
				vec3( t1Clearcoat.z, 0, t1Clearcoat.w )
			);
			vec3 fresnelClearcoat = material.clearcoatF0 * t2Clearcoat.x + ( material.clearcoatF90 - material.clearcoatF0 ) * t2Clearcoat.y;
			clearcoatSpecularDirect += lightColor * fresnelClearcoat * LTC_Evaluate( Ncc, viewDir, position, mInvClearcoat, rectCoords );
		#endif
	}
#endif
void RE_Direct_Physical( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	#ifdef USE_CLEARCOAT
		float dotNLcc = saturate( dot( geometryClearcoatNormal, directLight.direction ) );
		vec3 ccIrradiance = dotNLcc * directLight.color;
		clearcoatSpecularDirect += ccIrradiance * BRDF_GGX_Clearcoat( directLight.direction, geometryViewDir, geometryClearcoatNormal, material );
	#endif
	#ifdef USE_SHEEN
 
 		sheenSpecularDirect += irradiance * BRDF_Sheen( directLight.direction, geometryViewDir, geometryNormal, material.sheenColor, material.sheenRoughness );
 
 		float sheenAlbedoV = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
 		float sheenAlbedoL = IBLSheenBRDF( geometryNormal, directLight.direction, material.sheenRoughness );
 
 		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * max( sheenAlbedoV, sheenAlbedoL );
 
 		irradiance *= sheenEnergyComp;
 
 	#endif
	vec3 specularBRDF = BRDF_GGX( directLight.direction, geometryViewDir, geometryNormal, material );
	#ifdef USE_RETROREFLECTION
		vec3 retroViewDir = reflect( - geometryViewDir, geometryNormal );
		vec3 retroSpecularBRDF = BRDF_GGX( directLight.direction, retroViewDir, geometryNormal, material );
		specularBRDF = mix( specularBRDF, retroSpecularBRDF, saturate( material.retroreflectivity ) );
	#endif
	reflectedLight.directSpecular += irradiance * specularBRDF * material.multiScatteringCompensation;
	vec3 halfDir = normalize( directLight.direction + geometryViewDir );
	float dotVH = saturate( dot( geometryViewDir, halfDir ) );
	vec3 F = F_Schlick( material.specularColor, material.specularF90, dotVH );
	#ifdef USE_RETROREFLECTION
		vec3 retroHalfDir = normalize( directLight.direction + retroViewDir );
		float dotRetroVH = saturate( dot( retroViewDir, retroHalfDir ) );
		vec3 retroF = F_Schlick( material.specularColor, material.specularF90, dotRetroVH );
		F = mix( F, retroF, saturate( material.retroreflectivity ) );
	#endif
	#ifdef USE_DIFFUSE_ROUGHNESS
		vec3 diffuseBRDF = BRDF_EON( directLight.direction, geometryViewDir, geometryNormal, material.diffuseColor, material.diffuseRoughness ) * ( 1.0 - material.metalness );
	#else
		vec3 diffuseBRDF = BRDF_Lambert( material.diffuseContribution );
	#endif
	reflectedLight.directDiffuse += irradiance * diffuseBRDF * ( 1.0 - F );
}
void RE_IndirectDiffuse_Physical( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	vec3 singleScattering = vec3( 0.0 );
	vec3 multiScattering = vec3( 0.0 );
	#ifdef USE_IRIDESCENCE
		computeMultiscatteringIridescence( material.dfg, material.specularColor, material.specularF90, material.iridescence, material.iridescenceF0Dielectric, singleScattering, multiScattering );
	#else
		computeMultiscattering( material.dfg, material.specularColor, material.specularF90, singleScattering, multiScattering );
	#endif
	#ifdef USE_DIFFUSE_ROUGHNESS
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		vec3 diffuseAlbedo = EON_DirectionalAlbedo( material.diffuseColor, material.diffuseRoughness, dotNV ) * ( 1.0 - material.metalness );
		vec3 diffuse = irradiance * RECIPROCAL_PI * diffuseAlbedo * ( 1.0 - singleScattering - multiScattering );
	#else
		vec3 diffuse = irradiance * BRDF_Lambert( material.diffuseContribution ) * ( 1.0 - singleScattering - multiScattering );
	#endif
	#ifdef USE_SHEEN
		float sheenAlbedo = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
		sheenSpecularIndirect += irradiance * material.sheenColor * sheenAlbedo * RECIPROCAL_PI;
		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * sheenAlbedo;
		diffuse *= sheenEnergyComp;
	#endif
	reflectedLight.indirectDiffuse += diffuse;
}
void RE_IndirectSpecular_Physical( const in vec3 radiance, const in vec3 irradiance, const in vec3 clearcoatRadiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight) {
	#ifdef USE_CLEARCOAT
		clearcoatSpecularIndirect += clearcoatRadiance * EnvironmentBRDF( geometryClearcoatNormal, geometryViewDir, material.clearcoatF0, material.clearcoatF90, material.clearcoatRoughness );
	#endif
	#ifdef USE_SHEEN
		sheenSpecularIndirect += irradiance * material.sheenColor * IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness ) * RECIPROCAL_PI;
 	#endif
	vec3 singleScatteringDielectric = vec3( 0.0 );
	vec3 multiScatteringDielectric = vec3( 0.0 );
	vec3 singleScatteringMetallic = vec3( 0.0 );
	vec3 multiScatteringMetallic = vec3( 0.0 );
	#ifdef USE_IRIDESCENCE
		computeMultiscatteringIridescence( material.dfg, material.specularColor, material.specularF90, material.iridescence, material.iridescenceF0Dielectric, singleScatteringDielectric, multiScatteringDielectric );
		computeMultiscatteringIridescence( material.dfg, material.diffuseColor, material.specularF90, material.iridescence, material.iridescenceF0Metallic, singleScatteringMetallic, multiScatteringMetallic );
	#else
		computeMultiscattering( material.dfg, material.specularColor, material.specularF90, singleScatteringDielectric, multiScatteringDielectric );
		computeMultiscattering( material.dfg, material.diffuseColor, material.specularF90, singleScatteringMetallic, multiScatteringMetallic );
	#endif
	vec3 singleScattering = mix( singleScatteringDielectric, singleScatteringMetallic, material.metalness );
	vec3 multiScattering = mix( multiScatteringDielectric, multiScatteringMetallic, material.metalness );
	vec3 totalScatteringDielectric = singleScatteringDielectric + multiScatteringDielectric;
	#ifdef USE_DIFFUSE_ROUGHNESS
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		vec3 diffuse = EON_DirectionalAlbedo( material.diffuseColor, material.diffuseRoughness, dotNV ) * ( 1.0 - material.metalness ) * ( 1.0 - totalScatteringDielectric );
	#else
		vec3 diffuse = material.diffuseContribution * ( 1.0 - totalScatteringDielectric );
	#endif
	vec3 cosineWeightedIrradiance = irradiance * RECIPROCAL_PI;
	vec3 indirectSpecular = radiance * singleScattering;
	indirectSpecular += multiScattering * cosineWeightedIrradiance;
	vec3 indirectDiffuse = diffuse * cosineWeightedIrradiance;
	#ifdef USE_SHEEN
		float sheenAlbedo = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * sheenAlbedo;
		indirectSpecular *= sheenEnergyComp;
		indirectDiffuse *= sheenEnergyComp;
	#endif
	reflectedLight.indirectSpecular += indirectSpecular;
	reflectedLight.indirectDiffuse += indirectDiffuse;
}
#define RE_Direct				RE_Direct_Physical
#define RE_Direct_RectArea		RE_Direct_RectArea_Physical
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Physical
#define RE_IndirectSpecular		RE_IndirectSpecular_Physical
float computeSpecularOcclusion( const in float dotNV, const in float ambientOcclusion, const in float roughness ) {
	return saturate( pow( dotNV + ambientOcclusion, exp2( - 16.0 * roughness - 1.0 ) ) - 1.0 + ambientOcclusion );
}`,ox=`
vec3 geometryPosition = - vViewPosition;
vec3 geometryNormal = normal;
vec3 geometryViewDir = ( isOrthographic ) ? vec3( 0, 0, 1 ) : normalize( vViewPosition );
vec3 geometryClearcoatNormal = vec3( 0.0 );
#ifdef USE_CLEARCOAT
	geometryClearcoatNormal = clearcoatNormal;
#endif
#ifdef USE_IRIDESCENCE
	float dotNVi = saturate( dot( normal, geometryViewDir ) );
	if ( material.iridescenceThickness == 0.0 ) {
		material.iridescence = 0.0;
	} else {
		material.iridescence = saturate( material.iridescence );
	}
	if ( material.iridescence > 0.0 ) {
		vec3 iridescenceFresnelDielectric = evalIridescence( 1.0, material.iridescenceIOR, dotNVi, material.iridescenceThickness, material.specularColor );
		vec3 iridescenceFresnelMetallic = evalIridescence( 1.0, material.iridescenceIOR, dotNVi, material.iridescenceThickness, material.diffuseColor );
		material.iridescenceFresnel = mix( iridescenceFresnelDielectric, iridescenceFresnelMetallic, material.metalness );
		material.iridescenceF0Dielectric = Schlick_to_F0( iridescenceFresnelDielectric, 1.0, dotNVi );
		material.iridescenceF0Metallic = Schlick_to_F0( iridescenceFresnelMetallic, 1.0, dotNVi );
	}
#endif
#ifdef STANDARD
	float dotNVms = saturate( dot( geometryNormal, geometryViewDir ) );
	material.dfg = texture2D( dfgLUT, vec2( material.roughness, dotNVms ) ).rg;
	#if ( NUM_SUN_LIGHTS > 0 || NUM_DIR_LIGHTS > 0 || NUM_POINT_LIGHTS > 0 || NUM_SPOT_LIGHTS > 0 )
		float EssMs = material.dfg.x + material.dfg.y;
		material.multiScatteringCompensation = 1.0 + material.specularColorBlended * ( 1.0 / EssMs - 1.0 );
	#endif
#endif
IncidentLight directLight;
#if ( NUM_POINT_LIGHTS > 0 ) && defined( RE_Direct )
	PointLight pointLight;
	#if defined( USE_SHADOWMAP ) && NUM_POINT_LIGHT_SHADOWS > 0
	PointLightShadow pointLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHTS; i ++ ) {
		pointLight = pointLights[ i ];
		getPointLightInfo( pointLight, geometryPosition, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_POINT_LIGHT_SHADOWS ) && ( defined( SHADOWMAP_TYPE_PCF ) || defined( SHADOWMAP_TYPE_BASIC ) )
		pointLightShadow = pointLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getPointShadow( pointShadowMap[ i ], pointLightShadow.shadowMapSize, pointLightShadow.shadowIntensity, pointLightShadow.shadowBias, pointLightShadow.shadowRadius, vPointShadowCoord[ i ], pointLightShadow.shadowCameraNear, pointLightShadow.shadowCameraFar ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_SPOT_LIGHTS > 0 ) && defined( RE_Direct )
	SpotLight spotLight;
	vec4 spotColor;
	vec3 spotLightCoord;
	bool inSpotLightMap;
	#if defined( USE_SHADOWMAP ) && NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHTS; i ++ ) {
		spotLight = spotLights[ i ];
		getSpotLightInfo( spotLight, geometryPosition, directLight );
		#if ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#define SPOT_LIGHT_MAP_INDEX UNROLLED_LOOP_INDEX
		#elif ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		#define SPOT_LIGHT_MAP_INDEX NUM_SPOT_LIGHT_MAPS
		#else
		#define SPOT_LIGHT_MAP_INDEX ( UNROLLED_LOOP_INDEX - NUM_SPOT_LIGHT_SHADOWS + NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#endif
		#if ( SPOT_LIGHT_MAP_INDEX < NUM_SPOT_LIGHT_MAPS )
			spotLightCoord = vSpotLightCoord[ i ].xyz / vSpotLightCoord[ i ].w;
			inSpotLightMap = all( lessThan( abs( spotLightCoord * 2. - 1. ), vec3( 1.0 ) ) );
			spotColor = texture2D( spotLightMap[ SPOT_LIGHT_MAP_INDEX ], spotLightCoord.xy );
			directLight.color = inSpotLightMap ? directLight.color * spotColor.rgb : directLight.color;
		#endif
		#undef SPOT_LIGHT_MAP_INDEX
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		spotLightShadow = spotLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( spotShadowMap[ i ], spotLightShadow.shadowMapSize, spotLightShadow.shadowIntensity, spotLightShadow.shadowBias, spotLightShadow.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_SUN_LIGHTS > 0 ) && defined( RE_Direct )
	SunLight sunLight;
	#if defined( USE_SHADOWMAP ) && NUM_SUN_LIGHT_SHADOWS > 0
	SunLightShadow sunLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SUN_LIGHTS; i ++ ) {
		sunLight = sunLights[ i ];
		getSunLightInfo( sunLight, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_SUN_LIGHT_SHADOWS )
		sunLightShadow = sunLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getSunShadow( sunShadowMap[ i ], sunLightShadow, UNROLLED_LOOP_INDEX ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_DIR_LIGHTS > 0 ) && defined( RE_Direct )
	DirectionalLight directionalLight;
	#if defined( USE_SHADOWMAP ) && NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHTS; i ++ ) {
		directionalLight = directionalLights[ i ];
		getDirectionalLightInfo( directionalLight, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_DIR_LIGHT_SHADOWS )
		directionalLightShadow = directionalLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( directionalShadowMap[ i ], directionalLightShadow.shadowMapSize, directionalLightShadow.shadowIntensity, directionalLightShadow.shadowBias, directionalLightShadow.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_RECT_AREA_LIGHTS > 0 ) && defined( RE_Direct_RectArea )
	RectAreaLight rectAreaLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_RECT_AREA_LIGHTS; i ++ ) {
		rectAreaLight = rectAreaLights[ i ];
		RE_Direct_RectArea( rectAreaLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if defined( RE_IndirectDiffuse )
	vec3 iblIrradiance = vec3( 0.0 );
	vec3 irradiance = getAmbientLightIrradiance( ambientLightColor );
	#if defined( USE_LIGHT_PROBES )
		irradiance += getLightProbeIrradiance( lightProbe, geometryNormal );
	#endif
	#if ( NUM_HEMI_LIGHTS > 0 )
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_HEMI_LIGHTS; i ++ ) {
			irradiance += getHemisphereLightIrradiance( hemisphereLights[ i ], geometryNormal );
		}
		#pragma unroll_loop_end
	#endif
	#if NUM_LIGHT_PROBE_GRIDS > 0
		vec3 probeWorldPos = ( ( vec4( geometryPosition, 1.0 ) - viewMatrix[ 3 ] ) * viewMatrix ).xyz;
		vec3 probeWorldNormal = transformNormalByInverseViewMatrix( geometryNormal, viewMatrix );
		int probeGrid = - 1;
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_LIGHT_PROBE_GRIDS; i ++ ) {
			if ( isInsideLightProbeGrid( probeWorldPos, probeWorldNormal, probesMin[ i ], probesMax[ i ], probesResolution[ i ] ) ) probeGrid = UNROLLED_LOOP_INDEX;
		}
		#pragma unroll_loop_end
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_LIGHT_PROBE_GRIDS; i ++ ) {
			if ( probeGrid == UNROLLED_LOOP_INDEX ) irradiance += getLightProbeGridIrradiance( probesSH[ i ], probesMin[ i ], probesMax[ i ], probesResolution[ i ], probeWorldPos, probeWorldNormal );
		}
		#pragma unroll_loop_end
	#endif
#endif
#if defined( RE_IndirectSpecular )
	vec3 radiance = vec3( 0.0 );
	vec3 clearcoatRadiance = vec3( 0.0 );
#endif`,ax=`#if defined( RE_IndirectDiffuse )
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		vec3 lightMapIrradiance = lightMapTexel.rgb * lightMapIntensity;
		irradiance += lightMapIrradiance;
	#endif
	#if defined( USE_ENVMAP ) && defined( ENVMAP_TYPE_PMREM )
		#if defined( STANDARD ) || defined( LAMBERT ) || defined( PHONG )
			iblIrradiance += getIBLIrradiance( geometryNormal );
		#endif
	#endif
#endif
#if defined( USE_ENVMAP ) && defined( RE_IndirectSpecular )
	#ifdef USE_ANISOTROPY
		vec3 iblRadiance = getIBLAnisotropyRadiance( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
	#else
		vec3 iblRadiance = getIBLRadiance( geometryViewDir, geometryNormal, material.roughness );
	#endif
	#ifdef USE_RETROREFLECTION
		#ifdef USE_ANISOTROPY
			vec3 retroIBLRadiance = getIBLAnisotropyRetroRadiance( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
		#else
			vec3 retroIBLRadiance = getIBLRetroRadiance( geometryViewDir, geometryNormal, material.roughness );
		#endif
		iblRadiance = mix( iblRadiance, retroIBLRadiance, saturate( material.retroreflectivity ) );
	#endif
	radiance += iblRadiance;
	#ifdef USE_CLEARCOAT
		clearcoatRadiance += getIBLRadiance( geometryViewDir, geometryClearcoatNormal, material.clearcoatRoughness );
	#endif
#endif`,lx=`#if defined( RE_IndirectDiffuse )
	#if defined( LAMBERT ) || defined( PHONG )
		irradiance += iblIrradiance;
	#endif
	RE_IndirectDiffuse( irradiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif
#if defined( RE_IndirectSpecular )
	RE_IndirectSpecular( radiance, iblIrradiance, clearcoatRadiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif`,cx=`#if NUM_LIGHT_PROBE_GRIDS > 0
uniform highp sampler3D probesSH[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesMin[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesMax[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesResolution[ NUM_LIGHT_PROBE_GRIDS ];
bool isInsideLightProbeGrid( vec3 worldPos, vec3 worldNormal, vec3 probesMin, vec3 probesMax, vec3 probesResolution ) {
	vec3 spacing = ( probesMax - probesMin ) / probesResolution;
	vec3 samplePos = worldPos + worldNormal * spacing * 0.5;
	vec3 margin = spacing * 0.01;
	return all( greaterThanEqual( samplePos, probesMin - margin ) ) && all( lessThanEqual( samplePos, probesMax + margin ) );
}
vec3 getLightProbeGridIrradiance( highp sampler3D probesSH, vec3 probesMin, vec3 probesMax, vec3 probesResolution, vec3 worldPos, vec3 worldNormal ) {
	vec3 res = probesResolution;
	vec3 gridRange = probesMax - probesMin;
	vec3 probeSpacing = gridRange / res;
	vec3 samplePos = worldPos + worldNormal * probeSpacing * 0.5;
	vec3 uvw = clamp( ( samplePos - probesMin ) / gridRange, 0.5 / res, 1.0 - 0.5 / res );
	float nz          = res.z;
	float paddedSlices = nz + 2.0;
	float atlasDepth  = 7.0 * paddedSlices;
	float uvZBase     = uvw.z * nz + 1.0;
	vec4 s0 = texture( probesSH, vec3( uvw.xy, ( uvZBase                       ) / atlasDepth ) );
	vec4 s1 = texture( probesSH, vec3( uvw.xy, ( uvZBase +       paddedSlices   ) / atlasDepth ) );
	vec4 s2 = texture( probesSH, vec3( uvw.xy, ( uvZBase + 2.0 * paddedSlices   ) / atlasDepth ) );
	vec4 s3 = texture( probesSH, vec3( uvw.xy, ( uvZBase + 3.0 * paddedSlices   ) / atlasDepth ) );
	vec4 s4 = texture( probesSH, vec3( uvw.xy, ( uvZBase + 4.0 * paddedSlices   ) / atlasDepth ) );
	vec4 s5 = texture( probesSH, vec3( uvw.xy, ( uvZBase + 5.0 * paddedSlices   ) / atlasDepth ) );
	vec4 s6 = texture( probesSH, vec3( uvw.xy, ( uvZBase + 6.0 * paddedSlices   ) / atlasDepth ) );
	vec3 c0 = s0.xyz;
	vec3 c1 = vec3( s0.w, s1.xy );
	vec3 c2 = vec3( s1.zw, s2.x );
	vec3 c3 = s2.yzw;
	vec3 c4 = s3.xyz;
	vec3 c5 = vec3( s3.w, s4.xy );
	vec3 c6 = vec3( s4.zw, s5.x );
	vec3 c7 = s5.yzw;
	vec3 c8 = s6.xyz;
	float x = worldNormal.x, y = worldNormal.y, z = worldNormal.z;
	vec3 result = c0 * 0.886227;
	result += c1 * 2.0 * 0.511664 * y;
	result += c2 * 2.0 * 0.511664 * z;
	result += c3 * 2.0 * 0.511664 * x;
	result += c4 * 2.0 * 0.429043 * x * y;
	result += c5 * 2.0 * 0.429043 * y * z;
	result += c6 * ( 0.743125 * z * z - 0.247708 );
	result += c7 * 2.0 * 0.429043 * x * z;
	result += c8 * 0.429043 * ( x * x - y * y );
	return max( result, vec3( 0.0 ) );
}
#endif`,hx=`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	gl_FragDepth = vIsPerspective == 0.0 ? gl_FragCoord.z : log2( vFragDepth ) * logDepthBufFC * 0.5;
#endif`,ux=`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	uniform float logDepthBufFC;
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,dx=`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,fx=`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	vFragDepth = 1.0 + gl_Position.w;
	vIsPerspective = float( isPerspectiveMatrix( projectionMatrix ) );
#endif`,px=`#ifdef USE_MAP
	vec4 sampledDiffuseColor = texture2D( map, vMapUv );
	#ifdef DECODE_VIDEO_TEXTURE
		sampledDiffuseColor = sRGBTransferEOTF( sampledDiffuseColor );
	#endif
	diffuseColor *= sampledDiffuseColor;
#endif`,mx=`#ifdef USE_MAP
	uniform sampler2D map;
#endif`,gx=`#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
	#if defined( USE_POINTS_UV )
		vec2 uv = vUv;
	#else
		vec2 uv = ( uvTransform * vec3( gl_PointCoord.x, 1.0 - gl_PointCoord.y, 1 ) ).xy;
	#endif
#endif
#ifdef USE_MAP
	diffuseColor *= texture2D( map, uv );
#endif
#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, uv ).g;
#endif`,xx=`#if defined( USE_POINTS_UV )
	varying vec2 vUv;
#else
	#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
		uniform mat3 uvTransform;
	#endif
#endif
#ifdef USE_MAP
	uniform sampler2D map;
#endif
#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,vx=`float metalnessFactor = metalness;
#ifdef USE_METALNESSMAP
	vec4 texelMetalness = texture2D( metalnessMap, vMetalnessMapUv );
	metalnessFactor *= texelMetalness.b;
#endif`,_x=`#ifdef USE_METALNESSMAP
	uniform sampler2D metalnessMap;
#endif`,yx=`#ifdef USE_INSTANCING_MORPH
	float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	float morphTargetBaseInfluence = texelFetch( morphTexture, ivec2( 0, gl_InstanceID ), 0 ).r;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		morphTargetInfluences[i] =  texelFetch( morphTexture, ivec2( i + 1, gl_InstanceID ), 0 ).r;
	}
#endif`,Mx=`#if defined( USE_MORPHCOLORS )
	#if defined( USE_COLOR_ALPHA )
		vColor *= morphTargetBaseInfluence;
	#elif defined( USE_COLOR )
		vColor.rgb *= morphTargetBaseInfluence;
	#endif
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		#if defined( USE_COLOR_ALPHA )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor += getMorph( gl_VertexID, i, 2 ) * morphTargetInfluences[ i ];
		#elif defined( USE_COLOR )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor.rgb += getMorph( gl_VertexID, i, 2 ).rgb * morphTargetInfluences[ i ];
		#endif
	}
#endif`,bx=`#ifdef USE_MORPHNORMALS
	objectNormal *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) objectNormal += getMorph( gl_VertexID, i, 1 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,Sx=`#ifdef USE_MORPHTARGETS
	#ifndef USE_INSTANCING_MORPH
		uniform float morphTargetBaseInfluence;
		uniform float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	#endif
	uniform sampler2DArray morphTargetsTexture;
	uniform ivec2 morphTargetsTextureSize;
	vec4 getMorph( const in int vertexIndex, const in int morphTargetIndex, const in int offset ) {
		int texelIndex = vertexIndex * MORPHTARGETS_TEXTURE_STRIDE + offset;
		int y = texelIndex / morphTargetsTextureSize.x;
		int x = texelIndex - y * morphTargetsTextureSize.x;
		ivec3 morphUV = ivec3( x, y, morphTargetIndex );
		return texelFetch( morphTargetsTexture, morphUV, 0 );
	}
#endif`,Ex=`#ifdef USE_MORPHTARGETS
	transformed *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) transformed += getMorph( gl_VertexID, i, 0 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,wx=`float faceDirection = gl_FrontFacing ? 1.0 : - 1.0;
#ifdef FLAT_SHADED
	vec3 fdx = dFdx( vViewPosition );
	vec3 fdy = dFdy( vViewPosition );
	vec3 normal = normalize( cross( fdx, fdy ) );
#else
	vec3 normal = normalize( vNormal );
	#ifdef DOUBLE_SIDED
		normal *= faceDirection;
	#endif
#endif
#if defined( USE_NORMALMAP_TANGENTSPACE ) || defined( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY )
	#ifdef USE_TANGENT
		mat3 tbn = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn = getTangentFrame( - vViewPosition, normal,
		#if defined( USE_NORMALMAP )
			vNormalMapUv
		#elif defined( USE_CLEARCOAT_NORMALMAP )
			vClearcoatNormalMapUv
		#else
			vUv
		#endif
		);
	#endif
	#ifdef DOUBLE_SIDED
		tbn[0] *= faceDirection;
		tbn[1] *= faceDirection;
	#endif
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	#ifdef USE_TANGENT
		mat3 tbn2 = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn2 = getTangentFrame( - vViewPosition, normal, vClearcoatNormalMapUv );
	#endif
	#ifdef DOUBLE_SIDED
		tbn2[0] *= faceDirection;
		tbn2[1] *= faceDirection;
	#endif
#endif
vec3 nonPerturbedNormal = normal;`,Tx=`#ifdef USE_NORMALMAP_OBJECTSPACE
	normal = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	#ifdef FLIP_SIDED
		normal = - normal;
	#endif
	#ifdef DOUBLE_SIDED
		normal = normal * faceDirection;
	#endif
	normal = normalize( normalMatrix * normal );
#elif defined( USE_NORMALMAP_TANGENTSPACE )
	vec3 mapN = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	#if defined( USE_PACKED_NORMALMAP )
		mapN = vec3( mapN.xy, sqrt( saturate( 1.0 - dot( mapN.xy, mapN.xy ) ) ) );
	#endif
	mapN.xy *= normalScale;
	normal = normalize( tbn * mapN );
#elif defined( USE_BUMPMAP )
	normal = perturbNormalArb( - vViewPosition, normal, dHdxy_fwd(), faceDirection );
#endif`,Ax=`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,Rx=`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,Cx=`#ifndef FLAT_SHADED
	vNormal = normalize( transformedNormal );
	#ifdef USE_TANGENT
		vTangent = normalize( transformedTangent );
		vBitangent = normalize( cross( vNormal, vTangent ) * tangent.w );
		#ifdef FLIP_SIDED
			vBitangent = - vBitangent;
		#endif
	#endif
#endif`,Px=`#ifdef USE_NORMALMAP
	uniform sampler2D normalMap;
	uniform vec2 normalScale;
#endif
#ifdef USE_NORMALMAP_OBJECTSPACE
	uniform mat3 normalMatrix;
#endif
#if ! defined ( USE_TANGENT ) && ( defined ( USE_NORMALMAP_TANGENTSPACE ) || defined ( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY ) )
	mat3 getTangentFrame( vec3 eye_pos, vec3 surf_norm, vec2 uv ) {
		vec3 q0 = dFdx( eye_pos.xyz );
		vec3 q1 = dFdy( eye_pos.xyz );
		vec2 st0 = dFdx( uv.st );
		vec2 st1 = dFdy( uv.st );
		vec3 N = surf_norm;
		vec3 q1perp = cross( q1, N );
		vec3 q0perp = cross( N, q0 );
		vec3 T = q1perp * st0.x + q0perp * st1.x;
		vec3 B = q1perp * st0.y + q0perp * st1.y;
		float det = max( dot( T, T ), dot( B, B ) );
		float scale = ( det == 0.0 ) ? 0.0 : inversesqrt( det );
		return mat3( T * scale, B * scale, N );
	}
#endif`,Ix=`#ifdef USE_CLEARCOAT
	vec3 clearcoatNormal = nonPerturbedNormal;
#endif`,Lx=`#ifdef USE_CLEARCOAT_NORMALMAP
	vec3 clearcoatMapN = texture2D( clearcoatNormalMap, vClearcoatNormalMapUv ).xyz * 2.0 - 1.0;
	clearcoatMapN.xy *= clearcoatNormalScale;
	clearcoatNormal = normalize( tbn2 * clearcoatMapN );
#endif`,Nx=`#ifdef USE_CLEARCOATMAP
	uniform sampler2D clearcoatMap;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform sampler2D clearcoatNormalMap;
	uniform vec2 clearcoatNormalScale;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform sampler2D clearcoatRoughnessMap;
#endif`,Dx=`#ifdef USE_IRIDESCENCEMAP
	uniform sampler2D iridescenceMap;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform sampler2D iridescenceThicknessMap;
#endif`,Fx=`#ifdef OPAQUE
diffuseColor.a = 1.0;
#endif
#ifdef USE_TRANSMISSION
diffuseColor.a *= material.transmissionAlpha;
#endif
gl_FragColor = vec4( outgoingLight, diffuseColor.a );`,Ux=`vec3 packNormalToRGB( const in vec3 normal ) {
	return normalize( normal ) * 0.5 + 0.5;
}
vec3 unpackRGBToNormal( const in vec3 rgb ) {
	return 2.0 * rgb.xyz - 1.0;
}
const float PackUpscale = 256. / 255.;const float UnpackDownscale = 255. / 256.;const float ShiftRight8 = 1. / 256.;
const float Inv255 = 1. / 255.;
const vec4 PackFactors = vec4( 1.0, 256.0, 256.0 * 256.0, 256.0 * 256.0 * 256.0 );
const vec2 UnpackFactors2 = vec2( UnpackDownscale, 1.0 / PackFactors.g );
const vec3 UnpackFactors3 = vec3( UnpackDownscale / PackFactors.rg, 1.0 / PackFactors.b );
const vec4 UnpackFactors4 = vec4( UnpackDownscale / PackFactors.rgb, 1.0 / PackFactors.a );
vec4 packDepthToRGBA( const in float v ) {
	if( v <= 0.0 )
		return vec4( 0., 0., 0., 0. );
	if( v >= 1.0 )
		return vec4( 1., 1., 1., 1. );
	float vuf;
	float af = modf( v * PackFactors.a, vuf );
	float bf = modf( vuf * ShiftRight8, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec4( vuf * Inv255, gf * PackUpscale, bf * PackUpscale, af );
}
vec3 packDepthToRGB( const in float v ) {
	if( v <= 0.0 )
		return vec3( 0., 0., 0. );
	if( v >= 1.0 )
		return vec3( 1., 1., 1. );
	float vuf;
	float bf = modf( v * PackFactors.b, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec3( vuf * Inv255, gf * PackUpscale, bf );
}
vec2 packDepthToRG( const in float v ) {
	if( v <= 0.0 )
		return vec2( 0., 0. );
	if( v >= 1.0 )
		return vec2( 1., 1. );
	float vuf;
	float gf = modf( v * 256., vuf );
	return vec2( vuf * Inv255, gf );
}
float unpackRGBAToDepth( const in vec4 v ) {
	return dot( v, UnpackFactors4 );
}
float unpackRGBToDepth( const in vec3 v ) {
	return dot( v, UnpackFactors3 );
}
float unpackRGToDepth( const in vec2 v ) {
	return v.r * UnpackFactors2.r + v.g * UnpackFactors2.g;
}
vec4 pack2HalfToRGBA( const in vec2 v ) {
	vec4 r = vec4( v.x, fract( v.x * 255.0 ), v.y, fract( v.y * 255.0 ) );
	return vec4( r.x - r.y / 255.0, r.y, r.z - r.w / 255.0, r.w );
}
vec2 unpackRGBATo2Half( const in vec4 v ) {
	return vec2( v.x + ( v.y / 255.0 ), v.z + ( v.w / 255.0 ) );
}
float viewZToOrthographicDepth( const in float viewZ, const in float near, const in float far ) {
	return ( viewZ + near ) / ( near - far );
}
float orthographicDepthToViewZ( const in float depth, const in float near, const in float far ) {
	#ifdef USE_REVERSED_DEPTH_BUFFER
	
		return depth * ( far - near ) - far;
	#else
		return depth * ( near - far ) - near;
	#endif
}
float viewZToPerspectiveDepth( const in float viewZ, const in float near, const in float far ) {
	return ( ( near + viewZ ) * far ) / ( ( far - near ) * viewZ );
}
float perspectiveDepthToViewZ( const in float depth, const in float near, const in float far ) {
	
	#ifdef USE_REVERSED_DEPTH_BUFFER
		return ( near * far ) / ( ( near - far ) * depth - near );
	#else
		return ( near * far ) / ( ( far - near ) * depth - far );
	#endif
}`,Ox=`#ifdef PREMULTIPLIED_ALPHA
	gl_FragColor.rgb *= gl_FragColor.a;
#endif`,Bx=`vec4 mvPosition = vec4( transformed, 1.0 );
#ifdef USE_BATCHING
	mvPosition = batchingMatrix * mvPosition;
#endif
#ifdef USE_INSTANCING
	mvPosition = instanceMatrix * mvPosition;
#endif
mvPosition = modelViewMatrix * mvPosition;
gl_Position = projectionMatrix * mvPosition;`,kx=`#ifdef DITHERING
	gl_FragColor.rgb = dithering( gl_FragColor.rgb );
#endif`,zx=`#ifdef DITHERING
	vec3 dithering( vec3 color ) {
		float grid_position = rand( gl_FragCoord.xy );
		vec3 dither_shift_RGB = vec3( 0.25 / 255.0, -0.25 / 255.0, 0.25 / 255.0 );
		dither_shift_RGB = mix( 2.0 * dither_shift_RGB, -2.0 * dither_shift_RGB, grid_position );
		return color + dither_shift_RGB;
	}
#endif`,Hx=`float roughnessFactor = roughness;
#ifdef USE_ROUGHNESSMAP
	vec4 texelRoughness = texture2D( roughnessMap, vRoughnessMapUv );
	roughnessFactor *= texelRoughness.g;
#endif`,Vx=`#ifdef USE_ROUGHNESSMAP
	uniform sampler2D roughnessMap;
#endif`,Gx=`#if NUM_SPOT_LIGHT_COORDS > 0
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#if NUM_SPOT_LIGHT_MAPS > 0
	uniform sampler2D spotLightMap[ NUM_SPOT_LIGHT_MAPS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
		#define SUN_LIGHT_CASCADES 2
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow sunShadowMap[ NUM_SUN_LIGHT_SHADOWS ];
		#else
			uniform sampler2D sunShadowMap[ NUM_SUN_LIGHT_SHADOWS ];
		#endif
		uniform mat4 sunShadowMatrix[ NUM_SUN_LIGHT_SHADOWS * SUN_LIGHT_CASCADES ];
		uniform vec4 sunShadowCascade[ NUM_SUN_LIGHT_SHADOWS * SUN_LIGHT_CASCADES ];
		varying vec4 vSunShadowWorldPosition;
		varying vec3 vSunShadowWorldNormal;
		struct SunLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SunLightShadow sunLightShadows[ NUM_SUN_LIGHT_SHADOWS ];
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow directionalShadowMap[ NUM_DIR_LIGHT_SHADOWS ];
		#else
			uniform sampler2D directionalShadowMap[ NUM_DIR_LIGHT_SHADOWS ];
		#endif
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow spotShadowMap[ NUM_SPOT_LIGHT_SHADOWS ];
		#else
			uniform sampler2D spotShadowMap[ NUM_SPOT_LIGHT_SHADOWS ];
		#endif
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform samplerCubeShadow pointShadowMap[ NUM_POINT_LIGHT_SHADOWS ];
		#elif defined( SHADOWMAP_TYPE_BASIC )
			uniform samplerCube pointShadowMap[ NUM_POINT_LIGHT_SHADOWS ];
		#endif
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
	#if defined( SHADOWMAP_TYPE_PCF )
		float interleavedGradientNoise( vec2 position ) {
			return fract( 52.9829189 * fract( dot( position, vec2( 0.06711056, 0.00583715 ) ) ) );
		}
		vec2 vogelDiskSample( int sampleIndex, int samplesCount, float phi ) {
			const float goldenAngle = 2.399963229728653;
			float r = sqrt( ( float( sampleIndex ) + 0.5 ) / float( samplesCount ) );
			float theta = float( sampleIndex ) * goldenAngle + phi;
			return vec2( cos( theta ), sin( theta ) ) * r;
		}
	#endif
	#if defined( SHADOWMAP_TYPE_PCF )
		float getShadow( sampler2DShadow shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				vec2 texelSize = vec2( 1.0 ) / shadowMapSize;
				vec2 radius = shadowRadius * texelSize;
				float phi = interleavedGradientNoise( gl_FragCoord.xy ) * PI2;
				shadow = (
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 0, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 1, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 2, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 3, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 4, 5, phi ) * radius, shadowCoord.z ) )
				) * 0.2;
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#elif defined( SHADOWMAP_TYPE_VSM )
		float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				vec2 distribution = texture2D( shadowMap, shadowCoord.xy ).rg;
				float mean = distribution.x;
				float variance = distribution.y * distribution.y;
				#ifdef USE_REVERSED_DEPTH_BUFFER
					float hard_shadow = step( mean, shadowCoord.z );
				#else
					float hard_shadow = step( shadowCoord.z, mean );
				#endif
				
				if ( hard_shadow == 1.0 ) {
					shadow = 1.0;
				} else {
					variance = max( variance, 0.0000001 );
					float d = shadowCoord.z - mean;
					float p_max = variance / ( variance + d * d );
					p_max = clamp( ( p_max - 0.3 ) / 0.65, 0.0, 1.0 );
					shadow = max( hard_shadow, p_max );
				}
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#else
		float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				float depth = texture2D( shadowMap, shadowCoord.xy ).r;
				#ifdef USE_REVERSED_DEPTH_BUFFER
					shadow = step( depth, shadowCoord.z );
				#else
					shadow = step( shadowCoord.z, depth );
				#endif
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#endif
	#if NUM_SUN_LIGHT_SHADOWS > 0
		float getSunShadow(
			#if defined( SHADOWMAP_TYPE_PCF )
				sampler2DShadow shadowMap,
			#else
				sampler2D shadowMap,
			#endif
			SunLightShadow sunLightShadow,
			int shadowIndex
		) {
			vec4 shadowWorldPosition = vec4( vSunShadowWorldPosition.xyz + vSunShadowWorldNormal * sunLightShadow.shadowNormalBias, 1.0 );
			float viewDepth = vSunShadowWorldPosition.w;
			int cascadeOffset = shadowIndex * SUN_LIGHT_CASCADES;
			float shadow = 1.0;
			for ( int i = SUN_LIGHT_CASCADES - 1; i >= 0; i -- ) {
				vec4 cascade = sunShadowCascade[ cascadeOffset + i ];
				if ( viewDepth >= cascade.x && viewDepth < cascade.y ) {
					float cascadeShadow = getShadow(
						shadowMap,
						sunLightShadow.shadowMapSize,
						sunLightShadow.shadowIntensity,
						sunLightShadow.shadowBias,
						sunLightShadow.shadowRadius,
						sunShadowMatrix[ cascadeOffset + i ] * shadowWorldPosition
					);
					shadow = mix( cascadeShadow, shadow, smoothstep( cascade.z, cascade.y, viewDepth ) );
				}
			}
			return shadow;
		}
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
	#if defined( SHADOWMAP_TYPE_PCF )
	float getPointShadow( samplerCubeShadow shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord, float shadowCameraNear, float shadowCameraFar ) {
		float shadow = 1.0;
		vec3 lightToPosition = shadowCoord.xyz;
		vec3 bd3D = normalize( lightToPosition );
		vec3 absVec = abs( lightToPosition );
		float viewSpaceZ = max( max( absVec.x, absVec.y ), absVec.z );
		if ( viewSpaceZ - shadowCameraFar <= 0.0 && viewSpaceZ - shadowCameraNear >= 0.0 ) {
			float lightDistance = length( lightToPosition );
			float depthRange = shadowCameraFar - shadowCameraNear;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				float depthA = - shadowCameraNear / depthRange - shadowBias;
				float depthB = shadowCameraNear * shadowCameraFar / ( depthRange * lightDistance );
			#else
				float depthA = shadowCameraFar / depthRange + shadowBias;
				float depthB = - shadowCameraNear * shadowCameraFar / ( depthRange * lightDistance );
			#endif
			float texelSize = shadowRadius / shadowMapSize.x;
			vec3 absDir = abs( bd3D );
			vec3 tangent = absDir.x > absDir.z ? vec3( 0.0, 1.0, 0.0 ) : vec3( 1.0, 0.0, 0.0 );
			tangent = normalize( cross( bd3D, tangent ) );
			vec3 bitangent = cross( bd3D, tangent );
			float phi = interleavedGradientNoise( gl_FragCoord.xy ) * PI2;
			shadow = 0.0;
			for ( int i = 0; i < 5; i ++ ) {
				vec2 offset = vogelDiskSample( i, 5, phi );
				vec3 direction = bd3D + ( tangent * offset.x + bitangent * offset.y ) * texelSize;
				vec3 absDirection = abs( direction );
				float dp = depthA + depthB / max( max( absDirection.x, absDirection.y ), absDirection.z );
				shadow += texture( shadowMap, vec4( direction, dp ) );
			}
			shadow *= 0.2;
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
	#elif defined( SHADOWMAP_TYPE_BASIC )
	float getPointShadow( samplerCube shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord, float shadowCameraNear, float shadowCameraFar ) {
		float shadow = 1.0;
		vec3 lightToPosition = shadowCoord.xyz;
		vec3 absVec = abs( lightToPosition );
		float viewSpaceZ = max( max( absVec.x, absVec.y ), absVec.z );
		if ( viewSpaceZ - shadowCameraFar <= 0.0 && viewSpaceZ - shadowCameraNear >= 0.0 ) {
			float dp = ( shadowCameraFar * ( viewSpaceZ - shadowCameraNear ) ) / ( viewSpaceZ * ( shadowCameraFar - shadowCameraNear ) );
			dp += shadowBias;
			vec3 bd3D = normalize( lightToPosition );
			float depth = textureCube( shadowMap, bd3D ).r;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				depth = 1.0 - depth;
			#endif
			shadow = step( dp, depth );
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
	#endif
	#endif
#endif`,Wx=`#if NUM_SPOT_LIGHT_COORDS > 0
	uniform mat4 spotLightMatrix[ NUM_SPOT_LIGHT_COORDS ];
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
		varying vec4 vSunShadowWorldPosition;
		varying vec3 vSunShadowWorldNormal;
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		uniform mat4 directionalShadowMatrix[ NUM_DIR_LIGHT_SHADOWS ];
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		uniform mat4 pointShadowMatrix[ NUM_POINT_LIGHT_SHADOWS ];
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
#endif`,Xx=`#if ( defined( USE_SHADOWMAP ) && ( NUM_DIR_LIGHT_SHADOWS > 0 || NUM_SUN_LIGHT_SHADOWS > 0 || NUM_POINT_LIGHT_SHADOWS > 0 ) ) || ( NUM_SPOT_LIGHT_COORDS > 0 )
	#ifdef HAS_NORMAL
		vec3 shadowWorldNormal = transformNormalByInverseViewMatrix( transformedNormal, viewMatrix );
	#else
		vec3 shadowWorldNormal = vec3( 0.0 );
	#endif
	vec4 shadowWorldPosition;
#endif
#if defined( USE_SHADOWMAP )
	#if NUM_SUN_LIGHT_SHADOWS > 0
		vSunShadowWorldPosition = vec4( worldPosition.xyz, - mvPosition.z );
		vSunShadowWorldNormal = shadowWorldNormal;
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * directionalLightShadows[ i ].shadowNormalBias, 0 );
			vDirectionalShadowCoord[ i ] = directionalShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * pointLightShadows[ i ].shadowNormalBias, 0 );
			vPointShadowCoord[ i ] = pointShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
#endif
#if NUM_SPOT_LIGHT_COORDS > 0
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_COORDS; i ++ ) {
		shadowWorldPosition = worldPosition;
		#if ( defined( USE_SHADOWMAP ) && UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
			shadowWorldPosition.xyz += shadowWorldNormal * spotLightShadows[ i ].shadowNormalBias;
		#endif
		vSpotLightCoord[ i ] = spotLightMatrix[ i ] * shadowWorldPosition;
	}
	#pragma unroll_loop_end
#endif`,qx=`float getShadowMask() {
	float shadow = 1.0;
	#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
	SunLightShadow sunLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SUN_LIGHT_SHADOWS; i ++ ) {
		sunLight = sunLightShadows[ i ];
		shadow *= receiveShadow ? getSunShadow( sunShadowMap[ i ], sunLight, UNROLLED_LOOP_INDEX ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
		directionalLight = directionalLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( directionalShadowMap[ i ], directionalLight.shadowMapSize, directionalLight.shadowIntensity, directionalLight.shadowBias, directionalLight.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_SHADOWS; i ++ ) {
		spotLight = spotLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( spotShadowMap[ i ], spotLight.shadowMapSize, spotLight.shadowIntensity, spotLight.shadowBias, spotLight.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0 && ( defined( SHADOWMAP_TYPE_PCF ) || defined( SHADOWMAP_TYPE_BASIC ) )
	PointLightShadow pointLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
		pointLight = pointLightShadows[ i ];
		shadow *= receiveShadow ? getPointShadow( pointShadowMap[ i ], pointLight.shadowMapSize, pointLight.shadowIntensity, pointLight.shadowBias, pointLight.shadowRadius, vPointShadowCoord[ i ], pointLight.shadowCameraNear, pointLight.shadowCameraFar ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#endif
	return shadow;
}`,Yx=`#ifdef USE_SKINNING
	mat4 boneMatX = getBoneMatrix( skinIndex.x );
	mat4 boneMatY = getBoneMatrix( skinIndex.y );
	mat4 boneMatZ = getBoneMatrix( skinIndex.z );
	mat4 boneMatW = getBoneMatrix( skinIndex.w );
#endif`,Jx=`#ifdef USE_SKINNING
	uniform mat4 bindMatrix;
	uniform mat4 bindMatrixInverse;
	uniform highp sampler2D boneTexture;
	mat4 getBoneMatrix( const in float i ) {
		int size = textureSize( boneTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( boneTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( boneTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( boneTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( boneTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
#endif`,$x=`#ifdef USE_SKINNING
	vec4 skinVertex = bindMatrix * vec4( transformed, 1.0 );
	vec4 skinned = vec4( 0.0 );
	skinned += boneMatX * skinVertex * skinWeight.x;
	skinned += boneMatY * skinVertex * skinWeight.y;
	skinned += boneMatZ * skinVertex * skinWeight.z;
	skinned += boneMatW * skinVertex * skinWeight.w;
	transformed = ( bindMatrixInverse * skinned ).xyz;
#endif`,Zx=`#ifdef USE_SKINNING
	mat4 skinMatrix = mat4( 0.0 );
	skinMatrix += skinWeight.x * boneMatX;
	skinMatrix += skinWeight.y * boneMatY;
	skinMatrix += skinWeight.z * boneMatZ;
	skinMatrix += skinWeight.w * boneMatW;
	skinMatrix = bindMatrixInverse * skinMatrix * bindMatrix;
	objectNormal = vec4( skinMatrix * vec4( objectNormal, 0.0 ) ).xyz;
	#ifdef USE_TANGENT
		objectTangent = vec4( skinMatrix * vec4( objectTangent, 0.0 ) ).xyz;
	#endif
#endif`,jx=`float specularStrength;
#ifdef USE_SPECULARMAP
	vec4 texelSpecular = texture2D( specularMap, vSpecularMapUv );
	specularStrength = texelSpecular.r;
#else
	specularStrength = 1.0;
#endif`,Kx=`#ifdef USE_SPECULARMAP
	uniform sampler2D specularMap;
#endif`,Qx=`#if defined( TONE_MAPPING )
	gl_FragColor.rgb = toneMapping( gl_FragColor.rgb );
#endif`,ev=`#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
uniform float toneMappingExposure;
vec3 LinearToneMapping( vec3 color ) {
	return saturate( toneMappingExposure * color );
}
vec3 ReinhardToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	return saturate( color / ( vec3( 1.0 ) + color ) );
}
vec3 CineonToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	color = max( vec3( 0.0 ), color - 0.004 );
	return pow( ( color * ( 6.2 * color + 0.5 ) ) / ( color * ( 6.2 * color + 1.7 ) + 0.06 ), vec3( 2.2 ) );
}
vec3 RRTAndODTFit( vec3 v ) {
	vec3 a = v * ( v + 0.0245786 ) - 0.000090537;
	vec3 b = v * ( 0.983729 * v + 0.4329510 ) + 0.238081;
	return a / b;
}
vec3 ACESFilmicToneMapping( vec3 color ) {
	const mat3 ACESInputMat = mat3(
		vec3( 0.59719, 0.07600, 0.02840 ),		vec3( 0.35458, 0.90834, 0.13383 ),
		vec3( 0.04823, 0.01566, 0.83777 )
	);
	const mat3 ACESOutputMat = mat3(
		vec3(  1.60475, -0.10208, -0.00327 ),		vec3( -0.53108,  1.10813, -0.07276 ),
		vec3( -0.07367, -0.00605,  1.07602 )
	);
	color *= toneMappingExposure / 0.6;
	color = ACESInputMat * color;
	color = RRTAndODTFit( color );
	color = ACESOutputMat * color;
	return saturate( color );
}
const mat3 LINEAR_REC2020_TO_LINEAR_SRGB = mat3(
	vec3( 1.6605, - 0.1246, - 0.0182 ),
	vec3( - 0.5876, 1.1329, - 0.1006 ),
	vec3( - 0.0728, - 0.0083, 1.1187 )
);
const mat3 LINEAR_SRGB_TO_LINEAR_REC2020 = mat3(
	vec3( 0.6274, 0.0691, 0.0164 ),
	vec3( 0.3293, 0.9195, 0.0880 ),
	vec3( 0.0433, 0.0113, 0.8956 )
);
vec3 agxDefaultContrastApprox( vec3 x ) {
	vec3 x2 = x * x;
	vec3 x4 = x2 * x2;
	return + 15.5 * x4 * x2
		- 40.14 * x4 * x
		+ 31.96 * x4
		- 6.868 * x2 * x
		+ 0.4298 * x2
		+ 0.1191 * x
		- 0.00232;
}
vec3 AgXToneMapping( vec3 color ) {
	const mat3 AgXInsetMatrix = mat3(
		vec3( 0.856627153315983, 0.137318972929847, 0.11189821299995 ),
		vec3( 0.0951212405381588, 0.761241990602591, 0.0767994186031903 ),
		vec3( 0.0482516061458583, 0.101439036467562, 0.811302368396859 )
	);
	const mat3 AgXOutsetMatrix = mat3(
		vec3( 1.1271005818144368, - 0.1413297634984383, - 0.14132976349843826 ),
		vec3( - 0.11060664309660323, 1.157823702216272, - 0.11060664309660294 ),
		vec3( - 0.016493938717834573, - 0.016493938717834257, 1.2519364065950405 )
	);
	const float AgxMinEv = - 12.47393;	const float AgxMaxEv = 4.026069;
	color *= toneMappingExposure;
	color = LINEAR_SRGB_TO_LINEAR_REC2020 * color;
	color = AgXInsetMatrix * color;
	color = max( color, 1e-10 );	color = log2( color );
	color = ( color - AgxMinEv ) / ( AgxMaxEv - AgxMinEv );
	color = clamp( color, 0.0, 1.0 );
	color = agxDefaultContrastApprox( color );
	color = AgXOutsetMatrix * color;
	color = pow( max( vec3( 0.0 ), color ), vec3( 2.2 ) );
	color = LINEAR_REC2020_TO_LINEAR_SRGB * color;
	color = clamp( color, 0.0, 1.0 );
	return color;
}
vec3 NeutralToneMapping( vec3 color ) {
	const float StartCompression = 0.8 - 0.04;
	const float Desaturation = 0.15;
	color *= toneMappingExposure;
	float x = min( color.r, min( color.g, color.b ) );
	float offset = x < 0.08 ? x - 6.25 * x * x : 0.04;
	color -= offset;
	float peak = max( color.r, max( color.g, color.b ) );
	if ( peak < StartCompression ) return color;
	float d = 1. - StartCompression;
	float newPeak = 1. - d * d / ( peak + d - StartCompression );
	color *= newPeak / peak;
	float g = 1. - 1. / ( Desaturation * ( peak - newPeak ) + 1. );
	return mix( color, vec3( newPeak ), g );
}
vec3 CustomToneMapping( vec3 color ) { return color; }`,tv=`#ifdef USE_TRANSMISSION
	material.transmission = transmission;
	material.transmissionAlpha = 1.0;
	material.thickness = thickness;
	material.attenuationDistance = attenuationDistance;
	material.attenuationColor = attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		material.transmission *= texture2D( transmissionMap, vTransmissionMapUv ).r;
	#endif
	#ifdef USE_THICKNESSMAP
		material.thickness *= texture2D( thicknessMap, vThicknessMapUv ).g;
	#endif
	vec3 pos = vWorldPosition;
	vec3 v = normalize( cameraPosition - pos );
	vec3 n = transformNormalByInverseViewMatrix( normal, viewMatrix );
	vec4 transmitted = getIBLVolumeRefraction(
		n, v, material.roughness, material.diffuseContribution, material.specularColorBlended, material.specularF90,
		pos, modelMatrix, viewMatrix, projectionMatrix, material.dispersion, material.ior, material.thickness,
		material.attenuationColor, material.attenuationDistance );
	material.transmissionAlpha = mix( material.transmissionAlpha, transmitted.a, material.transmission );
	totalDiffuse = mix( totalDiffuse, transmitted.rgb, material.transmission );
#endif`,nv=`#ifdef USE_TRANSMISSION
	uniform float transmission;
	uniform float thickness;
	uniform float attenuationDistance;
	uniform vec3 attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		uniform sampler2D transmissionMap;
	#endif
	#ifdef USE_THICKNESSMAP
		uniform sampler2D thicknessMap;
	#endif
	uniform vec2 transmissionSamplerSize;
	uniform sampler2D transmissionSamplerMap;
	uniform mat4 modelMatrix;
	uniform mat4 projectionMatrix;
	varying vec3 vWorldPosition;
	float w0( float a ) {
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - a + 3.0 ) - 3.0 ) + 1.0 );
	}
	float w1( float a ) {
		return ( 1.0 / 6.0 ) * ( a *  a * ( 3.0 * a - 6.0 ) + 4.0 );
	}
	float w2( float a ){
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - 3.0 * a + 3.0 ) + 3.0 ) + 1.0 );
	}
	float w3( float a ) {
		return ( 1.0 / 6.0 ) * ( a * a * a );
	}
	float g0( float a ) {
		return w0( a ) + w1( a );
	}
	float g1( float a ) {
		return w2( a ) + w3( a );
	}
	float h0( float a ) {
		return - 1.0 + w1( a ) / ( w0( a ) + w1( a ) );
	}
	float h1( float a ) {
		return 1.0 + w3( a ) / ( w2( a ) + w3( a ) );
	}
	vec4 bicubic( sampler2D tex, vec2 uv, vec4 texelSize, float lod ) {
		uv = uv * texelSize.zw + 0.5;
		vec2 iuv = floor( uv );
		vec2 fuv = fract( uv );
		float g0x = g0( fuv.x );
		float g1x = g1( fuv.x );
		float h0x = h0( fuv.x );
		float h1x = h1( fuv.x );
		float h0y = h0( fuv.y );
		float h1y = h1( fuv.y );
		vec2 p0 = ( vec2( iuv.x + h0x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p1 = ( vec2( iuv.x + h1x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p2 = ( vec2( iuv.x + h0x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		vec2 p3 = ( vec2( iuv.x + h1x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		return g0( fuv.y ) * ( g0x * textureLod( tex, p0, lod ) + g1x * textureLod( tex, p1, lod ) ) +
			g1( fuv.y ) * ( g0x * textureLod( tex, p2, lod ) + g1x * textureLod( tex, p3, lod ) );
	}
	vec4 textureBicubic( sampler2D sampler, vec2 uv, float lod ) {
		vec2 fLodSize = vec2( textureSize( sampler, int( lod ) ) );
		vec2 cLodSize = vec2( textureSize( sampler, int( lod + 1.0 ) ) );
		vec2 fLodSizeInv = 1.0 / fLodSize;
		vec2 cLodSizeInv = 1.0 / cLodSize;
		vec4 fSample = bicubic( sampler, uv, vec4( fLodSizeInv, fLodSize ), floor( lod ) );
		vec4 cSample = bicubic( sampler, uv, vec4( cLodSizeInv, cLodSize ), ceil( lod ) );
		return mix( fSample, cSample, fract( lod ) );
	}
	vec3 getVolumeTransmissionRay( const in vec3 n, const in vec3 v, const in float thickness, const in float ior, const in mat4 modelMatrix ) {
		vec3 refractionVector = refract( - v, normalize( n ), 1.0 / ior );
		vec3 modelScale;
		modelScale.x = length( vec3( modelMatrix[ 0 ].xyz ) );
		modelScale.y = length( vec3( modelMatrix[ 1 ].xyz ) );
		modelScale.z = length( vec3( modelMatrix[ 2 ].xyz ) );
		return normalize( refractionVector ) * thickness * modelScale;
	}
	float applyIorToRoughness( const in float roughness, const in float ior ) {
		return roughness * clamp( ior * 2.0 - 2.0, 0.0, 1.0 );
	}
	vec4 getTransmissionSample( const in vec2 fragCoord, const in float roughness, const in float ior ) {
		float lod = log2( transmissionSamplerSize.x ) * applyIorToRoughness( roughness, ior );
		return textureBicubic( transmissionSamplerMap, fragCoord.xy, lod );
	}
	vec3 volumeAttenuation( const in float transmissionDistance, const in vec3 attenuationColor, const in float attenuationDistance ) {
		if ( isinf( attenuationDistance ) ) {
			return vec3( 1.0 );
		} else {
			vec3 attenuationCoefficient = -log( attenuationColor ) / attenuationDistance;
			vec3 transmittance = exp( - attenuationCoefficient * transmissionDistance );			return transmittance;
		}
	}
	vec4 getIBLVolumeRefraction( const in vec3 n, const in vec3 v, const in float roughness, const in vec3 diffuseColor,
		const in vec3 specularColor, const in float specularF90, const in vec3 position, const in mat4 modelMatrix,
		const in mat4 viewMatrix, const in mat4 projMatrix, const in float dispersion, const in float ior, const in float thickness,
		const in vec3 attenuationColor, const in float attenuationDistance ) {
		vec4 transmittedLight;
		vec3 transmittance;
		#ifdef USE_DISPERSION
			float halfSpread = ( ior - 1.0 ) * 0.025 * dispersion;
			vec3 iors = vec3( ior - halfSpread, ior, ior + halfSpread );
			for ( int i = 0; i < 3; i ++ ) {
				vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, iors[ i ], modelMatrix );
				vec3 refractedRayExit = position + transmissionRay;
				vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
				vec2 refractionCoords = ndcPos.xy / ndcPos.w;
				refractionCoords += 1.0;
				refractionCoords /= 2.0;
				vec4 transmissionSample = getTransmissionSample( refractionCoords, roughness, iors[ i ] );
				transmittedLight[ i ] = transmissionSample[ i ];
				transmittedLight.a += transmissionSample.a;
				transmittance[ i ] = diffuseColor[ i ] * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance )[ i ];
			}
			transmittedLight.a /= 3.0;
		#else
			vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, ior, modelMatrix );
			vec3 refractedRayExit = position + transmissionRay;
			vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
			vec2 refractionCoords = ndcPos.xy / ndcPos.w;
			refractionCoords += 1.0;
			refractionCoords /= 2.0;
			transmittedLight = getTransmissionSample( refractionCoords, roughness, ior );
			transmittance = diffuseColor * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance );
		#endif
		vec3 attenuatedColor = transmittance * transmittedLight.rgb;
		vec3 F = EnvironmentBRDF( n, v, specularColor, specularF90, roughness );
		float transmittanceFactor = ( transmittance.r + transmittance.g + transmittance.b ) / 3.0;
		return vec4( ( 1.0 - F ) * attenuatedColor, 1.0 - ( 1.0 - transmittedLight.a ) * transmittanceFactor );
	}
#endif`,iv=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	varying vec2 vDiffuseRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_SPECULARMAP
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,sv=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	uniform mat3 mapTransform;
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	uniform mat3 alphaMapTransform;
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	uniform mat3 lightMapTransform;
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	uniform mat3 aoMapTransform;
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	uniform mat3 bumpMapTransform;
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	uniform mat3 normalMapTransform;
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_DISPLACEMENTMAP
	uniform mat3 displacementMapTransform;
	varying vec2 vDisplacementMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	uniform mat3 emissiveMapTransform;
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	uniform mat3 metalnessMapTransform;
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	uniform mat3 roughnessMapTransform;
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	uniform mat3 diffuseRoughnessMapTransform;
	varying vec2 vDiffuseRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	uniform mat3 anisotropyMapTransform;
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	uniform mat3 clearcoatMapTransform;
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform mat3 clearcoatNormalMapTransform;
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform mat3 clearcoatRoughnessMapTransform;
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	uniform mat3 sheenColorMapTransform;
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	uniform mat3 sheenRoughnessMapTransform;
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	uniform mat3 iridescenceMapTransform;
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform mat3 iridescenceThicknessMapTransform;
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SPECULARMAP
	uniform mat3 specularMapTransform;
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	uniform mat3 specularColorMapTransform;
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	uniform mat3 specularIntensityMapTransform;
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,rv=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	vUv = vec3( uv, 1 ).xy;
#endif
#ifdef USE_MAP
	vMapUv = ( mapTransform * vec3( MAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ALPHAMAP
	vAlphaMapUv = ( alphaMapTransform * vec3( ALPHAMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_LIGHTMAP
	vLightMapUv = ( lightMapTransform * vec3( LIGHTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_AOMAP
	vAoMapUv = ( aoMapTransform * vec3( AOMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_BUMPMAP
	vBumpMapUv = ( bumpMapTransform * vec3( BUMPMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_NORMALMAP
	vNormalMapUv = ( normalMapTransform * vec3( NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_DISPLACEMENTMAP
	vDisplacementMapUv = ( displacementMapTransform * vec3( DISPLACEMENTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_EMISSIVEMAP
	vEmissiveMapUv = ( emissiveMapTransform * vec3( EMISSIVEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_METALNESSMAP
	vMetalnessMapUv = ( metalnessMapTransform * vec3( METALNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ROUGHNESSMAP
	vRoughnessMapUv = ( roughnessMapTransform * vec3( ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	vDiffuseRoughnessMapUv = ( diffuseRoughnessMapTransform * vec3( DIFFUSE_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ANISOTROPYMAP
	vAnisotropyMapUv = ( anisotropyMapTransform * vec3( ANISOTROPYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOATMAP
	vClearcoatMapUv = ( clearcoatMapTransform * vec3( CLEARCOATMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	vClearcoatNormalMapUv = ( clearcoatNormalMapTransform * vec3( CLEARCOAT_NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	vClearcoatRoughnessMapUv = ( clearcoatRoughnessMapTransform * vec3( CLEARCOAT_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCEMAP
	vIridescenceMapUv = ( iridescenceMapTransform * vec3( IRIDESCENCEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	vIridescenceThicknessMapUv = ( iridescenceThicknessMapTransform * vec3( IRIDESCENCE_THICKNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_COLORMAP
	vSheenColorMapUv = ( sheenColorMapTransform * vec3( SHEEN_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	vSheenRoughnessMapUv = ( sheenRoughnessMapTransform * vec3( SHEEN_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULARMAP
	vSpecularMapUv = ( specularMapTransform * vec3( SPECULARMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_COLORMAP
	vSpecularColorMapUv = ( specularColorMapTransform * vec3( SPECULAR_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	vSpecularIntensityMapUv = ( specularIntensityMapTransform * vec3( SPECULAR_INTENSITYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_TRANSMISSIONMAP
	vTransmissionMapUv = ( transmissionMapTransform * vec3( TRANSMISSIONMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_THICKNESSMAP
	vThicknessMapUv = ( thicknessMapTransform * vec3( THICKNESSMAP_UV, 1 ) ).xy;
#endif`,ov=`#if defined( USE_ENVMAP ) || defined( DISTANCE ) || defined ( USE_SHADOWMAP ) || defined ( USE_TRANSMISSION ) || NUM_SPOT_LIGHT_COORDS > 0
	vec4 worldPosition = vec4( transformed, 1.0 );
	#ifdef USE_BATCHING
		worldPosition = batchingMatrix * worldPosition;
	#endif
	#ifdef USE_INSTANCING
		worldPosition = instanceMatrix * worldPosition;
	#endif
	worldPosition = modelMatrix * worldPosition;
#endif`,av=`varying vec2 vUv;
uniform mat3 uvTransform;
void main() {
	vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	gl_Position = vec4( position.xy, 1.0, 1.0 );
}`,lv=`uniform sampler2D t2D;
uniform float backgroundIntensity;
varying vec2 vUv;
void main() {
	vec4 texColor = texture2D( t2D, vUv );
	#ifdef DECODE_VIDEO_TEXTURE
		texColor = vec4( mix( pow( texColor.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), texColor.rgb * 0.0773993808, vec3( lessThanEqual( texColor.rgb, vec3( 0.04045 ) ) ) ), texColor.w );
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,cv=`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,hv=`uniform float backgroundBlurriness;
uniform float backgroundIntensity;
uniform mat3 backgroundRotation;
varying vec3 vWorldDirection;
#include <envmap_common_pars_fragment>
void main() {
	#ifdef ENVMAP_TYPE_PMREM
		vec4 texColor = textureLod( envMap, backgroundRotation * vWorldDirection, roughnessToMip( backgroundBlurriness ) );
	#else
		vec4 texColor = textureCube( envMap, backgroundRotation * vWorldDirection );
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,uv=`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,dv=`uniform samplerCube tCube;
uniform float tFlip;
uniform float opacity;
varying vec3 vWorldDirection;
void main() {
	vec4 texColor = textureCube( tCube, vec3( tFlip * vWorldDirection.x, vWorldDirection.yz ) );
	gl_FragColor = texColor;
	gl_FragColor.a *= opacity;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,fv=`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
varying vec2 vHighPrecisionZW;
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vHighPrecisionZW = gl_Position.zw;
}`,pv=`#if DEPTH_PACKING == 3200
	uniform float opacity;
#endif
#include <common>
#include <packing>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
varying vec2 vHighPrecisionZW;
void main() {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#if DEPTH_PACKING == 3200
		diffuseColor.a = opacity;
	#endif
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <logdepthbuf_fragment>
	#ifdef USE_REVERSED_DEPTH_BUFFER
		float fragCoordZ = vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ];
	#else
		float fragCoordZ = 0.5 * vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ] + 0.5;
	#endif
	#if DEPTH_PACKING == 3200
		gl_FragColor = vec4( vec3( 1.0 - fragCoordZ ), opacity );
	#elif DEPTH_PACKING == 3201
		gl_FragColor = packDepthToRGBA( fragCoordZ );
	#elif DEPTH_PACKING == 3202
		gl_FragColor = vec4( packDepthToRGB( fragCoordZ ), 1.0 );
	#elif DEPTH_PACKING == 3203
		gl_FragColor = vec4( packDepthToRG( fragCoordZ ), 0.0, 1.0 );
	#endif
}`,mv=`#define DISTANCE
varying vec3 vWorldPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <worldpos_vertex>
	#include <clipping_planes_vertex>
	vWorldPosition = worldPosition.xyz;
}`,gv=`#define DISTANCE
uniform vec3 referencePosition;
uniform float nearDistance;
uniform float farDistance;
varying vec3 vWorldPosition;
#include <common>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	float dist = length( vWorldPosition - referencePosition );
	dist = ( dist - nearDistance ) / ( farDistance - nearDistance );
	dist = saturate( dist );
	gl_FragColor = vec4( dist, 0.0, 0.0, 1.0 );
}`,xv=`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
}`,vv=`uniform sampler2D tEquirect;
varying vec3 vWorldDirection;
#include <common>
void main() {
	vec3 direction = normalize( vWorldDirection );
	vec2 sampleUV = equirectUv( direction );
	gl_FragColor = texture2D( tEquirect, sampleUV );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,_v=`uniform float scale;
attribute float lineDistance;
varying float vLineDistance;
#include <common>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	vLineDistance = scale * lineDistance;
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,yv=`uniform vec3 diffuse;
uniform float opacity;
uniform float dashSize;
uniform float totalSize;
varying float vLineDistance;
#include <common>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	if ( mod( vLineDistance, totalSize ) > dashSize ) {
		discard;
	}
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,Mv=`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#if defined ( USE_ENVMAP ) || defined ( USE_SKINNING )
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinbase_vertex>
		#include <skinnormal_vertex>
		#include <defaultnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <fog_vertex>
}`,bv=`uniform vec3 diffuse;
uniform float opacity;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <fog_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		reflectedLight.indirectDiffuse += lightMapTexel.rgb * lightMapIntensity * RECIPROCAL_PI;
	#else
		reflectedLight.indirectDiffuse += vec3( 1.0 );
	#endif
	#include <aomap_fragment>
	reflectedLight.indirectDiffuse *= diffuseColor.rgb;
	vec3 outgoingLight = reflectedLight.indirectDiffuse;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,Sv=`#define LAMBERT
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,Ev=`#define LAMBERT
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_lambert_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_lambert_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,wv=`#define MATCAP
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <displacementmap_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
	vViewPosition = - mvPosition.xyz;
}`,Tv=`#define MATCAP
uniform vec3 diffuse;
uniform float opacity;
uniform sampler2D matcap;
varying vec3 vViewPosition;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	vec3 viewDir = normalize( vViewPosition );
	vec3 x = normalize( vec3( viewDir.z, 0.0, - viewDir.x ) );
	vec3 y = cross( viewDir, x );
	vec2 uv = vec2( dot( x, normal ), dot( y, normal ) ) * 0.495 + 0.5;
	#ifdef USE_MATCAP
		vec4 matcapColor = texture2D( matcap, uv );
	#else
		vec4 matcapColor = vec4( vec3( mix( 0.2, 0.8, uv.y ) ), 1.0 );
	#endif
	vec3 outgoingLight = diffuseColor.rgb * matcapColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,Av=`#define NORMAL
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	vViewPosition = - mvPosition.xyz;
#endif
}`,Rv=`#define NORMAL
uniform float opacity;
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <uv_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( 0.0, 0.0, 0.0, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	gl_FragColor = vec4( normalize( normal ) * 0.5 + 0.5, diffuseColor.a );
	#ifdef OPAQUE
		gl_FragColor.a = 1.0;
	#endif
}`,Cv=`#define PHONG
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,Pv=`#define PHONG
uniform vec3 diffuse;
uniform vec3 emissive;
uniform vec3 specular;
uniform float shininess;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_phong_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_phong_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + reflectedLight.directSpecular + reflectedLight.indirectSpecular + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,Iv=`#define STANDARD
varying vec3 vViewPosition;
#ifdef USE_TRANSMISSION
	varying vec3 vWorldPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
#ifdef USE_TRANSMISSION
	vWorldPosition = worldPosition.xyz;
#endif
}`,Lv=`#define STANDARD
#ifdef PHYSICAL
	#define IOR
	#define USE_SPECULAR
#endif
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float roughness;
uniform float metalness;
uniform float opacity;
#ifdef IOR
	uniform float ior;
#endif
#ifdef USE_SPECULAR
	uniform float specularIntensity;
	uniform vec3 specularColor;
	#ifdef USE_SPECULAR_COLORMAP
		uniform sampler2D specularColorMap;
	#endif
	#ifdef USE_SPECULAR_INTENSITYMAP
		uniform sampler2D specularIntensityMap;
	#endif
#endif
#ifdef USE_CLEARCOAT
	uniform float clearcoat;
	uniform float clearcoatRoughness;
#endif
#ifdef USE_DIFFUSE_ROUGHNESS
	uniform float diffuseRoughness;
	#ifdef USE_DIFFUSE_ROUGHNESSMAP
		uniform sampler2D diffuseRoughnessMap;
	#endif
#endif
#ifdef USE_DISPERSION
	uniform float dispersion;
#endif
#ifdef USE_RETROREFLECTION
	uniform float retroreflectivity;
#endif
#ifdef USE_IRIDESCENCE
	uniform float iridescence;
	uniform float iridescenceIOR;
	uniform float iridescenceThicknessMinimum;
	uniform float iridescenceThicknessMaximum;
#endif
#ifdef USE_SHEEN
	uniform vec3 sheenColor;
	uniform float sheenRoughness;
	#ifdef USE_SHEEN_COLORMAP
		uniform sampler2D sheenColorMap;
	#endif
	#ifdef USE_SHEEN_ROUGHNESSMAP
		uniform sampler2D sheenRoughnessMap;
	#endif
#endif
#ifdef USE_ANISOTROPY
	uniform vec2 anisotropyVector;
	#ifdef USE_ANISOTROPYMAP
		uniform sampler2D anisotropyMap;
	#endif
#endif
varying vec3 vViewPosition;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <iridescence_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_physical_pars_fragment>
#include <transmission_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <clearcoat_pars_fragment>
#include <iridescence_pars_fragment>
#include <roughnessmap_pars_fragment>
#include <metalnessmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <roughnessmap_fragment>
	#include <metalnessmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <clearcoat_normal_fragment_begin>
	#include <clearcoat_normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_physical_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 totalDiffuse = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse;
	vec3 totalSpecular = reflectedLight.directSpecular + reflectedLight.indirectSpecular;
	#include <transmission_fragment>
	vec3 outgoingLight = totalDiffuse + totalSpecular + totalEmissiveRadiance;
	#ifdef USE_SHEEN
 
		outgoingLight = outgoingLight + sheenSpecularDirect + sheenSpecularIndirect;
 
 	#endif
	#ifdef USE_CLEARCOAT
		float dotNVcc = saturate( dot( geometryClearcoatNormal, geometryViewDir ) );
		vec3 Fcc = F_Schlick( material.clearcoatF0, material.clearcoatF90, dotNVcc );
		outgoingLight = outgoingLight * ( 1.0 - material.clearcoat * Fcc ) + ( clearcoatSpecularDirect + clearcoatSpecularIndirect ) * material.clearcoat;
	#endif
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,Nv=`#define TOON
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,Dv=`#define TOON
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <gradientmap_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_toon_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_toon_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,Fv=`uniform float size;
uniform float scale;
#include <common>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
#ifdef USE_POINTS_UV
	varying vec2 vUv;
	uniform mat3 uvTransform;
#endif
void main() {
	#ifdef USE_POINTS_UV
		vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	#endif
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	gl_PointSize = size;
	#ifdef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) gl_PointSize *= ( scale / - mvPosition.z );
	#endif
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <fog_vertex>
}`,Uv=`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <color_pars_fragment>
#include <map_particle_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_particle_fragment>
	#include <color_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,Ov=`#include <common>
#include <batching_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <shadowmap_pars_vertex>
void main() {
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,Bv=`uniform vec3 color;
uniform float opacity;
#include <common>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <logdepthbuf_pars_fragment>
#include <shadowmap_pars_fragment>
#include <shadowmask_pars_fragment>
void main() {
	#include <logdepthbuf_fragment>
	gl_FragColor = vec4( color, opacity * ( 1.0 - getShadowMask() ) );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,kv=`uniform float rotation;
uniform vec2 center;
#include <common>
#include <uv_pars_vertex>
#include <fog_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	vec4 mvPosition = modelViewMatrix[ 3 ];
	vec2 scale = vec2( length( modelMatrix[ 0 ].xyz ), length( modelMatrix[ 1 ].xyz ) );
	#ifndef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) scale *= - mvPosition.z;
	#endif
	vec2 alignedPosition = ( position.xy - ( center - vec2( 0.5 ) ) ) * scale;
	vec2 rotatedPosition;
	rotatedPosition.x = cos( rotation ) * alignedPosition.x - sin( rotation ) * alignedPosition.y;
	rotatedPosition.y = sin( rotation ) * alignedPosition.x + cos( rotation ) * alignedPosition.y;
	mvPosition.xy += rotatedPosition;
	gl_Position = projectionMatrix * mvPosition;
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,zv=`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
}`,ot={alphahash_fragment:lg,alphahash_pars_fragment:cg,alphamap_fragment:hg,alphamap_pars_fragment:ug,alphatest_fragment:dg,alphatest_pars_fragment:fg,aomap_fragment:pg,aomap_pars_fragment:mg,batching_pars_vertex:gg,batching_vertex:xg,begin_vertex:vg,beginnormal_vertex:_g,bsdfs:yg,iridescence_fragment:Mg,bumpmap_pars_fragment:bg,clipping_planes_fragment:Sg,clipping_planes_pars_fragment:Eg,clipping_planes_pars_vertex:wg,clipping_planes_vertex:Tg,color_fragment:Ag,color_pars_fragment:Rg,color_pars_vertex:Cg,color_vertex:Pg,common:Ig,defaultnormal_vertex:Lg,displacementmap_pars_vertex:Ng,displacementmap_vertex:Dg,emissivemap_fragment:Fg,emissivemap_pars_fragment:Ug,colorspace_fragment:Og,colorspace_pars_fragment:Bg,envmap_fragment:kg,envmap_common_pars_fragment:zg,envmap_pars_fragment:Hg,envmap_pars_vertex:Vg,envmap_physical_pars_fragment:Qg,envmap_vertex:Gg,fog_vertex:Wg,fog_pars_vertex:Xg,fog_fragment:qg,fog_pars_fragment:Yg,gradientmap_pars_fragment:Jg,lightmap_pars_fragment:$g,lights_lambert_fragment:Zg,lights_lambert_pars_fragment:jg,lights_pars_begin:Kg,lights_toon_fragment:ex,lights_toon_pars_fragment:tx,lights_phong_fragment:nx,lights_phong_pars_fragment:ix,lights_physical_fragment:sx,lights_physical_pars_fragment:rx,lights_fragment_begin:ox,lights_fragment_maps:ax,lights_fragment_end:lx,lightprobes_pars_fragment:cx,logdepthbuf_fragment:hx,logdepthbuf_pars_fragment:ux,logdepthbuf_pars_vertex:dx,logdepthbuf_vertex:fx,map_fragment:px,map_pars_fragment:mx,map_particle_fragment:gx,map_particle_pars_fragment:xx,metalnessmap_fragment:vx,metalnessmap_pars_fragment:_x,morphinstance_vertex:yx,morphcolor_vertex:Mx,morphnormal_vertex:bx,morphtarget_pars_vertex:Sx,morphtarget_vertex:Ex,normal_fragment_begin:wx,normal_fragment_maps:Tx,normal_pars_fragment:Ax,normal_pars_vertex:Rx,normal_vertex:Cx,normalmap_pars_fragment:Px,clearcoat_normal_fragment_begin:Ix,clearcoat_normal_fragment_maps:Lx,clearcoat_pars_fragment:Nx,iridescence_pars_fragment:Dx,opaque_fragment:Fx,packing:Ux,premultiplied_alpha_fragment:Ox,project_vertex:Bx,dithering_fragment:kx,dithering_pars_fragment:zx,roughnessmap_fragment:Hx,roughnessmap_pars_fragment:Vx,shadowmap_pars_fragment:Gx,shadowmap_pars_vertex:Wx,shadowmap_vertex:Xx,shadowmask_pars_fragment:qx,skinbase_vertex:Yx,skinning_pars_vertex:Jx,skinning_vertex:$x,skinnormal_vertex:Zx,specularmap_fragment:jx,specularmap_pars_fragment:Kx,tonemapping_fragment:Qx,tonemapping_pars_fragment:ev,transmission_fragment:tv,transmission_pars_fragment:nv,uv_pars_fragment:iv,uv_pars_vertex:sv,uv_vertex:rv,worldpos_vertex:ov,background_vert:av,background_frag:lv,backgroundCube_vert:cv,backgroundCube_frag:hv,cube_vert:uv,cube_frag:dv,depth_vert:fv,depth_frag:pv,distance_vert:mv,distance_frag:gv,equirect_vert:xv,equirect_frag:vv,linedashed_vert:_v,linedashed_frag:yv,meshbasic_vert:Mv,meshbasic_frag:bv,meshlambert_vert:Sv,meshlambert_frag:Ev,meshmatcap_vert:wv,meshmatcap_frag:Tv,meshnormal_vert:Av,meshnormal_frag:Rv,meshphong_vert:Cv,meshphong_frag:Pv,meshphysical_vert:Iv,meshphysical_frag:Lv,meshtoon_vert:Nv,meshtoon_frag:Dv,points_vert:Fv,points_frag:Uv,shadow_vert:Ov,shadow_frag:Bv,sprite_vert:kv,sprite_frag:zv},Re={common:{diffuse:{value:new Ne(16777215)},opacity:{value:1},map:{value:null},mapTransform:{value:new Ye},alphaMap:{value:null},alphaMapTransform:{value:new Ye},alphaTest:{value:0}},specularmap:{specularMap:{value:null},specularMapTransform:{value:new Ye}},envmap:{envMap:{value:null},envMapRotation:{value:new Ye},reflectivity:{value:1},ior:{value:1.5},refractionRatio:{value:.98},dfgLUT:{value:null}},aomap:{aoMap:{value:null},aoMapIntensity:{value:1},aoMapTransform:{value:new Ye}},lightmap:{lightMap:{value:null},lightMapIntensity:{value:1},lightMapTransform:{value:new Ye}},bumpmap:{bumpMap:{value:null},bumpMapTransform:{value:new Ye},bumpScale:{value:1}},normalmap:{normalMap:{value:null},normalMapTransform:{value:new Ye},normalScale:{value:new ce(1,1)}},displacementmap:{displacementMap:{value:null},displacementMapTransform:{value:new Ye},displacementScale:{value:1},displacementBias:{value:0}},emissivemap:{emissiveMap:{value:null},emissiveMapTransform:{value:new Ye}},metalnessmap:{metalnessMap:{value:null},metalnessMapTransform:{value:new Ye}},roughnessmap:{roughnessMap:{value:null},roughnessMapTransform:{value:new Ye}},gradientmap:{gradientMap:{value:null}},fog:{fogDensity:{value:25e-5},fogNear:{value:1},fogFar:{value:2e3},fogColor:{value:new Ne(16777215)}},lights:{ambientLightColor:{value:[]},lightProbe:{value:[]},sunLights:{value:[],properties:{direction:{},color:{}}},sunLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},sunShadowMatrix:{value:[]},sunShadowCascade:{value:[]},directionalLights:{value:[],properties:{direction:{},color:{}}},directionalLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},directionalShadowMatrix:{value:[]},spotLights:{value:[],properties:{color:{},position:{},direction:{},distance:{},coneCos:{},penumbraCos:{},decay:{}}},spotLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},spotLightMap:{value:[]},spotLightMatrix:{value:[]},pointLights:{value:[],properties:{color:{},position:{},decay:{},distance:{}}},pointLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{},shadowCameraNear:{},shadowCameraFar:{}}},pointShadowMatrix:{value:[]},hemisphereLights:{value:[],properties:{direction:{},skyColor:{},groundColor:{}}},rectAreaLights:{value:[],properties:{color:{},position:{},width:{},height:{}}},ltc_1:{value:null},ltc_2:{value:null},probesSH:{value:[]},probesMin:{value:[]},probesMax:{value:[]},probesResolution:{value:[]}},points:{diffuse:{value:new Ne(16777215)},opacity:{value:1},size:{value:1},scale:{value:1},map:{value:null},alphaMap:{value:null},alphaMapTransform:{value:new Ye},alphaTest:{value:0},uvTransform:{value:new Ye}},sprite:{diffuse:{value:new Ne(16777215)},opacity:{value:1},center:{value:new ce(.5,.5)},rotation:{value:0},map:{value:null},mapTransform:{value:new Ye},alphaMap:{value:null},alphaMapTransform:{value:new Ye},alphaTest:{value:0}}},Ii={basic:{uniforms:Tn([Re.common,Re.specularmap,Re.envmap,Re.aomap,Re.lightmap,Re.fog]),vertexShader:ot.meshbasic_vert,fragmentShader:ot.meshbasic_frag},lambert:{uniforms:Tn([Re.common,Re.specularmap,Re.envmap,Re.aomap,Re.lightmap,Re.emissivemap,Re.bumpmap,Re.normalmap,Re.displacementmap,Re.fog,Re.lights,{emissive:{value:new Ne(0)},envMapIntensity:{value:1}}]),vertexShader:ot.meshlambert_vert,fragmentShader:ot.meshlambert_frag},phong:{uniforms:Tn([Re.common,Re.specularmap,Re.envmap,Re.aomap,Re.lightmap,Re.emissivemap,Re.bumpmap,Re.normalmap,Re.displacementmap,Re.fog,Re.lights,{emissive:{value:new Ne(0)},specular:{value:new Ne(1118481)},shininess:{value:30},envMapIntensity:{value:1}}]),vertexShader:ot.meshphong_vert,fragmentShader:ot.meshphong_frag},standard:{uniforms:Tn([Re.common,Re.envmap,Re.aomap,Re.lightmap,Re.emissivemap,Re.bumpmap,Re.normalmap,Re.displacementmap,Re.roughnessmap,Re.metalnessmap,Re.fog,Re.lights,{emissive:{value:new Ne(0)},roughness:{value:1},metalness:{value:0},envMapIntensity:{value:1}}]),vertexShader:ot.meshphysical_vert,fragmentShader:ot.meshphysical_frag},toon:{uniforms:Tn([Re.common,Re.aomap,Re.lightmap,Re.emissivemap,Re.bumpmap,Re.normalmap,Re.displacementmap,Re.gradientmap,Re.fog,Re.lights,{emissive:{value:new Ne(0)}}]),vertexShader:ot.meshtoon_vert,fragmentShader:ot.meshtoon_frag},matcap:{uniforms:Tn([Re.common,Re.bumpmap,Re.normalmap,Re.displacementmap,Re.fog,{matcap:{value:null}}]),vertexShader:ot.meshmatcap_vert,fragmentShader:ot.meshmatcap_frag},points:{uniforms:Tn([Re.points,Re.fog]),vertexShader:ot.points_vert,fragmentShader:ot.points_frag},dashed:{uniforms:Tn([Re.common,Re.fog,{scale:{value:1},dashSize:{value:1},totalSize:{value:2}}]),vertexShader:ot.linedashed_vert,fragmentShader:ot.linedashed_frag},depth:{uniforms:Tn([Re.common,Re.displacementmap]),vertexShader:ot.depth_vert,fragmentShader:ot.depth_frag},normal:{uniforms:Tn([Re.common,Re.bumpmap,Re.normalmap,Re.displacementmap,{opacity:{value:1}}]),vertexShader:ot.meshnormal_vert,fragmentShader:ot.meshnormal_frag},sprite:{uniforms:Tn([Re.sprite,Re.fog]),vertexShader:ot.sprite_vert,fragmentShader:ot.sprite_frag},background:{uniforms:{uvTransform:{value:new Ye},t2D:{value:null},backgroundIntensity:{value:1}},vertexShader:ot.background_vert,fragmentShader:ot.background_frag},backgroundCube:{uniforms:{envMap:{value:null},backgroundBlurriness:{value:0},backgroundIntensity:{value:1},backgroundRotation:{value:new Ye}},vertexShader:ot.backgroundCube_vert,fragmentShader:ot.backgroundCube_frag},cube:{uniforms:{tCube:{value:null},tFlip:{value:-1},opacity:{value:1}},vertexShader:ot.cube_vert,fragmentShader:ot.cube_frag},equirect:{uniforms:{tEquirect:{value:null}},vertexShader:ot.equirect_vert,fragmentShader:ot.equirect_frag},distance:{uniforms:Tn([Re.common,Re.displacementmap,{referencePosition:{value:new M},nearDistance:{value:1},farDistance:{value:1e3}}]),vertexShader:ot.distance_vert,fragmentShader:ot.distance_frag},shadow:{uniforms:Tn([Re.lights,Re.fog,{color:{value:new Ne(0)},opacity:{value:1}}]),vertexShader:ot.shadow_vert,fragmentShader:ot.shadow_frag}};Ii.physical={uniforms:Tn([Ii.standard.uniforms,{clearcoat:{value:0},clearcoatMap:{value:null},clearcoatMapTransform:{value:new Ye},clearcoatNormalMap:{value:null},clearcoatNormalMapTransform:{value:new Ye},clearcoatNormalScale:{value:new ce(1,1)},clearcoatRoughness:{value:0},clearcoatRoughnessMap:{value:null},clearcoatRoughnessMapTransform:{value:new Ye},diffuseRoughness:{value:0},diffuseRoughnessMap:{value:null},diffuseRoughnessMapTransform:{value:new Ye},dispersion:{value:0},retroreflectivity:{value:0},iridescence:{value:0},iridescenceMap:{value:null},iridescenceMapTransform:{value:new Ye},iridescenceIOR:{value:1.3},iridescenceThicknessMinimum:{value:100},iridescenceThicknessMaximum:{value:400},iridescenceThicknessMap:{value:null},iridescenceThicknessMapTransform:{value:new Ye},sheen:{value:0},sheenColor:{value:new Ne(0)},sheenColorMap:{value:null},sheenColorMapTransform:{value:new Ye},sheenRoughness:{value:1},sheenRoughnessMap:{value:null},sheenRoughnessMapTransform:{value:new Ye},transmission:{value:0},transmissionMap:{value:null},transmissionMapTransform:{value:new Ye},transmissionSamplerSize:{value:new ce},transmissionSamplerMap:{value:null},thickness:{value:0},thicknessMap:{value:null},thicknessMapTransform:{value:new Ye},attenuationDistance:{value:0},attenuationColor:{value:new Ne(0)},specularColor:{value:new Ne(1,1,1)},specularColorMap:{value:null},specularColorMapTransform:{value:new Ye},specularIntensity:{value:1},specularIntensityMap:{value:null},specularIntensityMapTransform:{value:new Ye},anisotropyVector:{value:new ce},anisotropyMap:{value:null},anisotropyMapTransform:{value:new Ye}}]),vertexShader:ot.meshphysical_vert,fragmentShader:ot.meshphysical_frag};var dc={r:0,b:0,g:0},Hv=new Ce,mp=new Ye;mp.set(-1,0,0,0,1,0,0,0,1);function Vv(n,e,t,i,s,r){let o=new Ne(0),a=s===!0?0:1,l,c,h=null,d=0,u=null;function f(_){let T=_.isScene===!0?_.background:null;if(T&&T.isTexture){let y=_.backgroundBlurriness>0;T=e.get(T,y)}return T}function p(_){let T=!1,y=f(_);y===null?g(o,a):y&&y.isColor&&(g(y,1),T=!0);let A=n.xr.getEnvironmentBlendMode();A==="additive"?t.buffers.color.setClear(0,0,0,1,r):A==="alpha-blend"&&t.buffers.color.setClear(0,0,0,0,r),(n.autoClear||T)&&(t.buffers.depth.setTest(!0),t.buffers.depth.setMask(!0),t.buffers.color.setMask(!0),n.clear(n.autoClearColor,n.autoClearDepth,n.autoClearStencil))}function v(_,T){let y=f(T);y&&y.isCubeTexture?(c===void 0&&(c=new me(new Jn(1,1,1),new It({name:"BackgroundCubeMaterial",uniforms:tr(Ii.backgroundCube.uniforms),vertexShader:Ii.backgroundCube.vertexShader,fragmentShader:Ii.backgroundCube.fragmentShader,side:Wt,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),c.geometry.deleteAttribute("normal"),c.geometry.deleteAttribute("uv"),c.onBeforeRender=function(A,w,x){this.matrixWorld.copyPosition(x.matrixWorld)},Object.defineProperty(c.material,"envMap",{get:function(){return this.uniforms.envMap.value}}),i.update(c)),c.material.uniforms.envMap.value=y,c.material.uniforms.backgroundBlurriness.value=T.backgroundBlurriness,c.material.uniforms.backgroundIntensity.value=T.backgroundIntensity,c.material.uniforms.backgroundRotation.value.setFromMatrix4(Hv.makeRotationFromEuler(T.backgroundRotation)).transpose(),y.isRenderTargetTexture===!1&&c.material.uniforms.backgroundRotation.value.premultiply(mp),c.material.toneMapped=ht.getTransfer(y.colorSpace)!==vt,(h!==y||d!==y.version||u!==n.toneMapping)&&(c.material.needsUpdate=!0,h=y,d=y.version,u=n.toneMapping),c.layers.enableAll(),_.unshift(c,c.geometry,c.material,0,0,null)):y&&y.isTexture&&(l===void 0&&(l=new me(new Ri(2,2),new It({name:"BackgroundMaterial",uniforms:tr(Ii.background.uniforms),vertexShader:Ii.background.vertexShader,fragmentShader:Ii.background.fragmentShader,side:xs,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),l.geometry.deleteAttribute("normal"),Object.defineProperty(l.material,"map",{get:function(){return this.uniforms.t2D.value}}),i.update(l)),l.material.uniforms.t2D.value=y,l.material.uniforms.backgroundIntensity.value=T.backgroundIntensity,l.material.toneMapped=ht.getTransfer(y.colorSpace)!==vt,y.matrixAutoUpdate===!0&&y.updateMatrix(),l.material.uniforms.uvTransform.value.copy(y.matrix),(h!==y||d!==y.version||u!==n.toneMapping)&&(l.material.needsUpdate=!0,h=y,d=y.version,u=n.toneMapping),l.layers.enableAll(),_.unshift(l,l.geometry,l.material,0,0,null))}function g(_,T){_.getRGB(dc,tu(n)),t.buffers.color.setClear(dc.r,dc.g,dc.b,T,r)}function m(){c!==void 0&&(c.geometry.dispose(),c.material.dispose(),c=void 0),l!==void 0&&(l.geometry.dispose(),l.material.dispose(),l=void 0)}return{getClearColor:function(){return o},setClearColor:function(_,T=1){o.set(_),a=T,g(o,a)},getClearAlpha:function(){return a},setClearAlpha:function(_){a=_,g(o,a)},render:p,addToRenderList:v,dispose:m}}function Gv(n,e){let t=n.getParameter(n.MAX_VERTEX_ATTRIBS),i={},s=u(null),r=s,o=!1;function a(U,k,W,I,X){let J=!1,q=d(U,I,W,k);r!==q&&(r=q,c(r.object)),J=f(U,I,W,X),J&&p(U,I,W,X),X!==null&&e.update(X,n.ELEMENT_ARRAY_BUFFER),(J||o)&&(o=!1,y(U,k,W,I),X!==null&&n.bindBuffer(n.ELEMENT_ARRAY_BUFFER,e.get(X).buffer))}function l(){return n.createVertexArray()}function c(U){return n.bindVertexArray(U)}function h(U){return n.deleteVertexArray(U)}function d(U,k,W,I){let X=I.wireframe===!0,J=i[k.id];J===void 0&&(J={},i[k.id]=J);let q=U.isInstancedMesh===!0?U.id:0,re=J[q];re===void 0&&(re={},J[q]=re);let Z=re[W.id];Z===void 0&&(Z={},re[W.id]=Z);let ne=Z[X];return ne===void 0&&(ne=u(l()),Z[X]=ne),ne}function u(U){let k=[],W=[],I=[];for(let X=0;X<t;X++)k[X]=0,W[X]=0,I[X]=0;return{geometry:null,program:null,wireframe:!1,newAttributes:k,enabledAttributes:W,attributeDivisors:I,object:U,attributes:{},index:null}}function f(U,k,W,I){let X=r.attributes,J=k.attributes,q=0,re=W.getAttributes();for(let Z in re)if(re[Z].location>=0){let oe=X[Z],Le=J[Z];if(Le===void 0&&(Z==="instanceMatrix"&&U.instanceMatrix&&(Le=U.instanceMatrix),Z==="instanceColor"&&U.instanceColor&&(Le=U.instanceColor)),oe===void 0||oe.attribute!==Le||Le&&oe.data!==Le.data)return!0;q++}return r.attributesNum!==q||r.index!==I}function p(U,k,W,I){let X={},J=k.attributes,q=0,re=W.getAttributes();for(let Z in re)if(re[Z].location>=0){let oe=J[Z];oe===void 0&&(Z==="instanceMatrix"&&U.instanceMatrix&&(oe=U.instanceMatrix),Z==="instanceColor"&&U.instanceColor&&(oe=U.instanceColor));let Le={};Le.attribute=oe,oe&&oe.data&&(Le.data=oe.data),X[Z]=Le,q++}r.attributes=X,r.attributesNum=q,r.index=I}function v(){let U=r.newAttributes;for(let k=0,W=U.length;k<W;k++)U[k]=0}function g(U){m(U,0)}function m(U,k){let W=r.newAttributes,I=r.enabledAttributes,X=r.attributeDivisors;W[U]=1,I[U]===0&&(n.enableVertexAttribArray(U),I[U]=1),X[U]!==k&&(n.vertexAttribDivisor(U,k),X[U]=k)}function _(){let U=r.newAttributes,k=r.enabledAttributes;for(let W=0,I=k.length;W<I;W++)k[W]!==U[W]&&(n.disableVertexAttribArray(W),k[W]=0)}function T(U,k,W,I,X,J,q){q===!0?n.vertexAttribIPointer(U,k,W,X,J):n.vertexAttribPointer(U,k,W,I,X,J)}function y(U,k,W,I){v();let X=I.attributes,J=W.getAttributes(),q=k.defaultAttributeValues;for(let re in J){let Z=J[re];if(Z.location>=0){let ne=X[re];if(ne===void 0&&(re==="instanceMatrix"&&U.instanceMatrix&&(ne=U.instanceMatrix),re==="instanceColor"&&U.instanceColor&&(ne=U.instanceColor)),ne!==void 0){let oe=ne.normalized,Le=ne.itemSize,Ge=e.get(ne);if(Ge===void 0)continue;let Q=Ge.buffer,we=Ge.type,De=Ge.bytesPerElement,Ie=we===n.INT||we===n.UNSIGNED_INT||ne.gpuType===Rl;if(ne.isInterleavedBufferAttribute){let ge=ne.data,We=ge.isInterleavedBuffer===!0?ge.stride:ge.itemSize,Rt=ne.offset;if(ge.isInstancedInterleavedBuffer||ge.isInstancedBufferAttribute){for(let Ve=0;Ve<Z.locationSize;Ve++)m(Z.location+Ve,ge.meshPerAttribute);U.isInstancedMesh!==!0&&I._maxInstanceCount===void 0&&(I._maxInstanceCount=ge.meshPerAttribute*ge.count)}else for(let Ve=0;Ve<Z.locationSize;Ve++)g(Z.location+Ve);n.bindBuffer(n.ARRAY_BUFFER,Q);for(let Ve=0;Ve<Z.locationSize;Ve++)T(Z.location+Ve,Le/Z.locationSize,we,oe,We*De,(Rt+Le/Z.locationSize*Ve)*De,Ie)}else{if(ne.isInstancedBufferAttribute){for(let ge=0;ge<Z.locationSize;ge++)m(Z.location+ge,ne.meshPerAttribute);U.isInstancedMesh!==!0&&I._maxInstanceCount===void 0&&(I._maxInstanceCount=ne.meshPerAttribute*ne.count)}else for(let ge=0;ge<Z.locationSize;ge++)g(Z.location+ge);n.bindBuffer(n.ARRAY_BUFFER,Q);for(let ge=0;ge<Z.locationSize;ge++)T(Z.location+ge,Le/Z.locationSize,we,oe,Le*De,Le/Z.locationSize*ge*De,Ie)}}else if(q!==void 0){let oe=q[re];if(oe!==void 0)switch(oe.length){case 2:n.vertexAttrib2fv(Z.location,oe);break;case 3:n.vertexAttrib3fv(Z.location,oe);break;case 4:n.vertexAttrib4fv(Z.location,oe);break;default:n.vertexAttrib1fv(Z.location,oe)}}}}_()}function A(){L();for(let U in i){let k=i[U];for(let W in k){let I=k[W];for(let X in I){let J=I[X];for(let q in J)h(J[q].object),delete J[q];delete I[X]}}delete i[U]}}function w(U){if(i[U.id]===void 0)return;let k=i[U.id];for(let W in k){let I=k[W];for(let X in I){let J=I[X];for(let q in J)h(J[q].object),delete J[q];delete I[X]}}delete i[U.id]}function x(U){for(let k in i){let W=i[k];for(let I in W){let X=W[I];if(X[U.id]===void 0)continue;let J=X[U.id];for(let q in J)h(J[q].object),delete J[q];delete X[U.id]}}}function b(U){for(let k in i){let W=i[k],I=U.isInstancedMesh===!0?U.id:0,X=W[I];if(X!==void 0){for(let J in X){let q=X[J];for(let re in q)h(q[re].object),delete q[re];delete X[J]}delete W[I],Object.keys(W).length===0&&delete i[k]}}}function L(){P(),o=!0,r!==s&&(r=s,c(r.object))}function P(){s.geometry=null,s.program=null,s.wireframe=!1}return{setup:a,reset:L,resetDefaultState:P,dispose:A,releaseStatesOfGeometry:w,releaseStatesOfObject:b,releaseStatesOfProgram:x,initAttributes:v,enableAttribute:g,disableUnusedAttributes:_}}function Wv(n,e,t){let i;function s(l){i=l}function r(l,c){n.drawArrays(i,l,c),t.update(c,i,1)}function o(l,c,h){h!==0&&(n.drawArraysInstanced(i,l,c,h),t.update(c,i,h))}function a(l,c,h){if(h===0)return;e.get("WEBGL_multi_draw").multiDrawArraysWEBGL(i,l,0,c,0,h);let u=0;for(let f=0;f<h;f++)u+=c[f];t.update(u,i,1)}this.setMode=s,this.render=r,this.renderInstances=o,this.renderMultiDraw=a}function Xv(n,e,t,i){let s;function r(){if(s!==void 0)return s;if(e.has("EXT_texture_filter_anisotropic")===!0){let x=e.get("EXT_texture_filter_anisotropic");s=n.getParameter(x.MAX_TEXTURE_MAX_ANISOTROPY_EXT)}else s=0;return s}function o(x){return!(x!==Nn&&i.convert(x)!==n.getParameter(n.IMPLEMENTATION_COLOR_READ_FORMAT))}function a(x){let b=x===Qt&&(e.has("EXT_color_buffer_half_float")||e.has("EXT_color_buffer_float"));return!(x!==zn&&x!==Hn&&!b&&i.convert(x)!==n.getParameter(n.IMPLEMENTATION_COLOR_READ_TYPE))}function l(x){if(x==="highp"){if(n.getShaderPrecisionFormat(n.VERTEX_SHADER,n.HIGH_FLOAT).precision>0&&n.getShaderPrecisionFormat(n.FRAGMENT_SHADER,n.HIGH_FLOAT).precision>0)return"highp";x="mediump"}return x==="mediump"&&n.getShaderPrecisionFormat(n.VERTEX_SHADER,n.MEDIUM_FLOAT).precision>0&&n.getShaderPrecisionFormat(n.FRAGMENT_SHADER,n.MEDIUM_FLOAT).precision>0?"mediump":"lowp"}let c=t.precision!==void 0?t.precision:"highp",h=l(c);h!==c&&(qe("WebGLRenderer:",c,"not supported, using",h,"instead."),c=h);let d=t.reversedDepthBuffer===!0&&e.has("EXT_clip_control"),u=t.logarithmicDepthBuffer===!0&&d===!1;t.reversedDepthBuffer===!0&&d===!1&&qe("WebGLRenderer: Unable to use reversed depth buffer due to missing EXT_clip_control extension. Fallback to default depth buffer."),t.logarithmicDepthBuffer===!0&&d===!0&&qe("WebGLRenderer: Logarithmic depth buffer is ignored when reversed depth buffer is enabled.");let f=n.getParameter(n.MAX_TEXTURE_IMAGE_UNITS),p=n.getParameter(n.MAX_VERTEX_TEXTURE_IMAGE_UNITS),v=n.getParameter(n.MAX_TEXTURE_SIZE),g=n.getParameter(n.MAX_CUBE_MAP_TEXTURE_SIZE),m=n.getParameter(n.MAX_VERTEX_ATTRIBS),_=n.getParameter(n.MAX_VERTEX_UNIFORM_VECTORS),T=n.getParameter(n.MAX_VARYING_VECTORS),y=n.getParameter(n.MAX_FRAGMENT_UNIFORM_VECTORS),A=n.getParameter(n.MAX_SAMPLES),w=n.getParameter(n.SAMPLES);return{isWebGL2:!0,getMaxAnisotropy:r,getMaxPrecision:l,textureFormatReadable:o,textureTypeReadable:a,precision:c,logarithmicDepthBuffer:u,reversedDepthBuffer:d,maxTextures:f,maxVertexTextures:p,maxTextureSize:v,maxCubemapSize:g,maxAttributes:m,maxVertexUniforms:_,maxVaryings:T,maxFragmentUniforms:y,maxSamples:A,samples:w}}function qv(n){let e=this,t=null,i=0,s=!1,r=!1,o=new fn,a=new Ye,l={value:null,needsUpdate:!1};this.uniform=l,this.numPlanes=0,this.numIntersection=0,this.init=function(d,u){let f=d.length!==0||u||i!==0||s;return s=u,i=d.length,f},this.beginShadows=function(){r=!0,h(null)},this.endShadows=function(){r=!1},this.setGlobalState=function(d,u){t=h(d,u,0)},this.setState=function(d,u,f){let p=d.clippingPlanes,v=d.clipIntersection,g=d.clipShadows,m=n.get(d);if(!s||p===null||p.length===0||r&&!g)r?h(null):c();else{let _=r?0:i,T=_*4,y=m.clippingState||null;l.value=y,y=h(p,u,T,f);for(let A=0;A!==T;++A)y[A]=t[A];m.clippingState=y,this.numIntersection=v?this.numPlanes:0,this.numPlanes+=_}};function c(){l.value!==t&&(l.value=t,l.needsUpdate=i>0),e.numPlanes=i,e.numIntersection=0}function h(d,u,f,p){let v=d!==null?d.length:0,g=null;if(v!==0){if(g=l.value,p!==!0||g===null){let m=f+v*4,_=u.matrixWorldInverse;a.getNormalMatrix(_),(g===null||g.length<m)&&(g=new Float32Array(m));for(let T=0,y=f;T!==v;++T,y+=4)o.copy(d[T]).applyMatrix4(_,a),o.normal.toArray(g,y),g[y+3]=o.constant}l.value=g,l.needsUpdate=!0}return e.numPlanes=v,e.numIntersection=0,g}}var ys=class extends sn{constructor(e=1,t={}){super(e,e,t),this.isWebGLCubeRenderTarget=!0;let i={width:e,height:e,depth:1},s=[i,i,i,i,i,i];this.texture=new So(s),this._setTextureOptions(t),this.texture.isRenderTargetTexture=!0}fromEquirectangularTexture(e,t){this.texture.type=t.type,this.texture.colorSpace=t.colorSpace,this.texture.generateMipmaps=t.generateMipmaps,this.texture.minFilter=t.minFilter,this.texture.magFilter=t.magFilter;let i={uniforms:{tEquirect:{value:null}},vertexShader:`

				varying vec3 vWorldDirection;

				vec3 transformDirection( in vec3 dir, in mat4 matrix ) {

					return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );

				}

				void main() {

					vWorldDirection = transformDirection( position, modelMatrix );

					#include <begin_vertex>
					#include <project_vertex>

				}
			`,fragmentShader:`

				uniform sampler2D tEquirect;

				varying vec3 vWorldDirection;

				#include <common>

				void main() {

					vec3 direction = normalize( vWorldDirection );

					vec2 sampleUV = equirectUv( direction );

					gl_FragColor = texture2D( tEquirect, sampleUV );

				}
			`},s=new Jn(5,5,5),r=new It({name:"CubemapFromEquirect",uniforms:tr(i.uniforms),vertexShader:i.vertexShader,fragmentShader:i.fragmentShader,side:Wt,blending:$i});r.uniforms.tEquirect.value=t;let o=new me(s,r),a=t.minFilter;return t.minFilter===ui&&(t.minFilter=Xt),new Ji(1,10,this).update(e,o),t.minFilter=a,o.geometry.dispose(),o.material.dispose(),this}clear(e,t=!0,i=!0,s=!0){let r=e.getRenderTarget();for(let o=0;o<6;o++)e.setRenderTarget(this,o),e.clear(t,i,s);e.setRenderTarget(r)}},Yf=256,Yv=3,Jv=20,gp=256,xp=16,$v=3,Zv=new M,jv=new Ne,Ur=class n{constructor(e){this._renderer=e,this._cubeSize=0,this._sourceTarget=null,this._cubeCamera=new Ji(1,10,null),this._boxMesh=new me(new Jn(5,5,5),null),this._cubemapMaterial=null,this._equirectMaterial=null,this._blurMaterial=null,this._ggxMaterial=null,this._integrationMaterial=null}fromScene(e,t=0,i=.1,s=100,r={}){let{size:o=256,position:a=Zv}=r,l=this._renderer;this._setSize(o);let c=this._allocateTarget(),h=this._getSourceTarget(!0);t>0&&(h.texture.mipmapsAutoUpdate=!1);let d=l.autoClear,u=l.autoClearColor,f=l.autoClearDepth,p=l.autoClearStencil,v=e.background;l.autoClear=!0,l.autoClearColor=!0,l.autoClearDepth=!0,l.autoClearStencil=!0,v===null&&(e.background=l.getClearColor(jv));let g=new Ji(i,s,h);return g.position.copy(a),g.update(l,e),l.autoClear=d,l.autoClearColor=u,l.autoClearDepth=f,l.autoClearStencil=p,e.background=v,t>0&&(h.texture.mipmapsAutoUpdate=!0,this._blur(c,t)),this._applyPMREM(c),c}fromEquirectangular(e,t=null){return this._fromTexture(e,t)}fromCubemap(e,t=null){return this._fromTexture(e,t)}compileCubemapShader(){this._cubemapMaterial===null&&(this._cubemapMaterial=Zf(),this._compileMaterial(this._cubemapMaterial))}compileEquirectangularShader(){this._equirectMaterial===null&&(this._equirectMaterial=$f(),this._compileMaterial(this._equirectMaterial))}dispose(){this._sourceTarget!==null&&this._sourceTarget.dispose(),this._cubemapMaterial!==null&&this._cubemapMaterial.dispose(),this._equirectMaterial!==null&&this._equirectMaterial.dispose(),this._blurMaterial!==null&&this._blurMaterial.dispose(),this._ggxMaterial!==null&&this._ggxMaterial.dispose(),this._integrationMaterial!==null&&this._integrationMaterial.dispose(),this._boxMesh.geometry.dispose()}static lodToRoughness(e,t){return t>0?1-Math.sqrt(1-e/t):0}_setSize(e){this._cubeSize=Math.max(Yf,Gf(e))}_fromTexture(e,t){e.mapping===Qs||e.mapping===Nr?this._setSize(e.image.length===0?Yf:e.image[0].width||e.image[0].image.width):this._setSize(e.image.width/4);let i=t||this._allocateTarget();return this._textureToCubemap(e),this._applyPMREM(i),i}_allocateTarget(){let e=this._cubeSize,t=Jf(e,!1,!1),i=Math.log2(e)-Yv;for(let s=0;s<=i;s++)t.texture.mipmaps.push({width:e>>s,height:e>>s});return t.texture.name="PMREM",t.texture.isPMREMTexture=!0,t}_getSourceTarget(e=!1){let t=this._cubeSize,i=this._sourceTarget;return(i===null||i.width!==t||e&&i.depthBuffer===!1)&&(i!==null&&i.dispose(),this._sourceTarget=Jf(t,!0,e)),this._sourceTarget}_compileMaterial(e){this._boxMesh.material=e,this._renderer.compile(this._boxMesh,this._cubeCamera.children[0])}_renderCube(e,t,i){let s=this._boxMesh,r=this._cubeCamera;s.material=i,r.renderTarget=e,r.activeMipmapLevel=t;let o=e.width>>t;e.viewport.set(0,0,o,o),r.update(this._renderer,s),e.viewport.set(0,0,e.width,e.height)}_textureToCubemap(e){let t;e.mapping===Qs||e.mapping===Nr?(this._cubemapMaterial===null&&(this._cubemapMaterial=Zf()),t=this._cubemapMaterial,t.uniforms.flipEnvMap.value=e.isRenderTargetTexture===!1?-1:1):(this._equirectMaterial===null&&(this._equirectMaterial=$f()),t=this._equirectMaterial),t.uniforms.envMap.value=e,this._renderCube(this._getSourceTarget(),0,t)}_applyPMREM(e){this._ggxMaterial===null&&(this._ggxMaterial=Kv(),this._integrationMaterial=Qv());let t=this._cubeSize,i=e.texture.mipmaps.length-1,s=this._ggxMaterial.uniforms;s.envMap.value=this._sourceTarget.texture;let r=this._integrationMaterial.uniforms;r.envMap.value=this._sourceTarget.texture,r.sourceLod.value=Math.log2(t/xp);for(let o=0;o<=i;o++){let a=n.lodToRoughness(o,i);if(o>i-$v)r.roughness.value=a,this._renderCube(e,o,this._integrationMaterial);else{let l=a>0?Math.log2(t)+.5*Math.log2(6/(gp*Math.pow(a,4)))+.5:0;s.roughness.value=a,s.lodBias.value=l,this._renderCube(e,o,this._ggxMaterial)}}}_blur(e,t){this._blurMaterial===null&&(this._blurMaterial=e_());let i=this._blurMaterial,s=i.uniforms,r=this._sourceTarget;s.sigma.value=Math.min(t,Math.PI)/Math.SQRT2,s.envMap.value=r.texture,this._renderCube(e,0,i),s.envMap.value=e.texture,this._renderCube(r,0,i)}};function Jf(n,e,t){return new ys(n,{minFilter:ui,generateMipmaps:e,type:Qt,colorSpace:fo,depthBuffer:t})}function Zo(n,e,t){return new It({name:n,uniforms:e,vertexShader:ot.cube_vert,fragmentShader:t,side:Wt,blending:$i,depthTest:!1,depthWrite:!1})}function Kv(){return Zo("PMREMGGXConvolution",{envMap:{value:null},roughness:{value:0},lodBias:{value:0}},`

		#define GGX_SAMPLES ${gp}u

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float roughness;
		uniform float lodBias;

		#include <common>

		// Van der Corput radical inverse
		float radicalInverse_VdC( uint bits ) {

			bits = ( bits << 16u ) | ( bits >> 16u );
			bits = ( ( bits & 0x55555555u ) << 1u ) | ( ( bits & 0xAAAAAAAAu ) >> 1u );
			bits = ( ( bits & 0x33333333u ) << 2u ) | ( ( bits & 0xCCCCCCCCu ) >> 2u );
			bits = ( ( bits & 0x0F0F0F0Fu ) << 4u ) | ( ( bits & 0xF0F0F0F0u ) >> 4u );
			bits = ( ( bits & 0x00FF00FFu ) << 8u ) | ( ( bits & 0xFF00FF00u ) >> 8u );
			return float( bits ) * 2.3283064365386963e-10; // / 0x100000000

		}

		// Hammersley sequence
		vec2 hammersley( uint i, uint N ) {

			return vec2( float( i ) / float( N ), radicalInverse_VdC( i ) );

		}

		void main() {

			vec3 N = normalize( vWorldDirection );

			// For very low roughness, just sample the environment directly
			if ( roughness < 0.001 ) {

				gl_FragColor = vec4( textureLod( envMap, N, 0.0 ).rgb, 1.0 );
				return;

			}

			float alpha = roughness * roughness;
			float alpha2 = alpha * alpha;

			// Tangent space basis for VNDF sampling
			vec3 up = abs( N.z ) < 0.999 ? vec3( 0.0, 0.0, 1.0 ) : vec3( 1.0, 0.0, 0.0 );
			vec3 tangent = normalize( cross( up, N ) );
			vec3 bitangent = cross( N, tangent );

			vec3 prefilteredColor = vec3( 0.0 );
			float totalWeight = 0.0;

			for ( uint i = 0u; i < GGX_SAMPLES; i ++ ) {

				vec2 Xi = hammersley( i, GGX_SAMPLES );

				// With V = N, sample the reflected direction directly.
				float invQ = 1.0 / ( 1.0 - Xi.x + alpha2 * Xi.x );
				float NdotL = ( 1.0 - Xi.x - alpha2 * Xi.x ) * invQ;

				if ( NdotL > 0.0 ) {

					float phi = 2.0 * PI * Xi.y;
					float sinTheta = 2.0 * alpha * sqrt( Xi.x * ( 1.0 - Xi.x ) ) * invQ;
					vec3 L = N * NdotL + ( tangent * cos( phi ) + bitangent * sin( phi ) ) * sinTheta;

					// Match the source mip to the sample's solid angle. The terms
					// independent of the sample are precomputed in lodBias.
					float d = alpha2 * invQ;
					float lod = max( log2( d ) + lodBias, 0.0 );

					// Weight by NdotL for the split-sum approximation
					prefilteredColor += textureLod( envMap, L, lod ).rgb * NdotL;
					totalWeight += NdotL;

				}

			}

			gl_FragColor = vec4( prefilteredColor / totalWeight, 1.0 );

		}
	`)}function Qv(){return Zo("PMREMGGXIntegration",{envMap:{value:null},roughness:{value:0},sourceLod:{value:0},sourceSize:{value:xp}},`

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float roughness;
		uniform float sourceLod;
		uniform int sourceSize;

		void main() {

			vec3 N = normalize( vWorldDirection );

			float alpha = roughness * roughness;
			float alpha2 = alpha * alpha;

			float texelSize = 2.0 / float( sourceSize );

			vec3 prefilteredColor = vec3( 0.0 );
			float totalWeight = 0.0;

			// Pair opposite texels: only the one in N's hemisphere contributes.
			for ( int face = 0; face < 3; face ++ ) {

				for ( int y = 0; y < sourceSize; y ++ ) {

					for ( int x = 0; x < sourceSize; x ++ ) {

						vec2 uv = ( vec2( x, y ) + 0.5 ) * texelSize - 1.0;
						vec3 texelDirection = face == 0 ? vec3( 1.0, uv ) : ( face == 1 ? vec3( uv.x, 1.0, uv.y ) : vec3( uv, 1.0 ) );

						float invDistance = inversesqrt( 1.0 + dot( uv, uv ) );
						float NdotL = dot( N, texelDirection );
						texelDirection *= NdotL < 0.0 ? - 1.0 : 1.0;
						NdotL = abs( NdotL ) * invDistance;

						// With V = N, NdotH squared is ( 1 + NdotL ) / 2. Common factors
						// in the GGX distribution and texel solid angle cancel when normalized.
						float d = 1.0 + alpha2 + ( alpha2 - 1.0 ) * NdotL;
						float weight = NdotL * invDistance * invDistance * invDistance / ( d * d );

						prefilteredColor += textureLod( envMap, texelDirection, sourceLod ).rgb * weight;
						totalWeight += weight;

					}

				}

			}

			gl_FragColor = vec4( prefilteredColor / totalWeight, 1.0 );

		}
	`)}function e_(){return Zo("PMREMSphericalGaussianBlur",{envMap:{value:null},sigma:{value:0}},`

		#define SAMPLES ${Jv}
		#define GOLDEN_ANGLE 2.39996322973

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float sigma;

		#include <common>

		void main() {

			vec3 outputDirection = normalize( vWorldDirection );

			vec3 up = abs( outputDirection.z ) < 0.999 ? vec3( 0.0, 0.0, 1.0 ) : vec3( 1.0, 0.0, 0.0 );
			vec3 tangent = normalize( cross( up, outputDirection ) );
			vec3 bitangent = cross( outputDirection, tangent );

			// Truncate the kernel at three standard deviations or at the antipode.
			float thetaMax = min( 3.0 * sigma, PI );
			float truncation = 1.0 - exp( - 0.5 * thetaMax * thetaMax / ( sigma * sigma ) );

			vec3 accumColor = vec3( 0.0 );
			float accumWeight = 0.0;

			for ( int i = 0; i < SAMPLES; i ++ ) {

				// Stratified inverse-CDF sampling of the Gaussian, placed on a golden-angle spiral.
				float stratum = ( float( i ) + 0.5 ) / float( SAMPLES );
				float theta = sigma * sqrt( - 2.0 * log( 1.0 - stratum * truncation ) );
				float phi = float( i ) * GOLDEN_ANGLE;

				vec3 offset = cos( phi ) * tangent + sin( phi ) * bitangent;
				vec3 sampleDirection = cos( theta ) * outputDirection + sin( theta ) * offset;

				// Correct the planar sample density to solid angle.
				float weight = sin( theta ) / theta;

				accumColor += weight * textureLod( envMap, sampleDirection, 0.0 ).rgb;
				accumWeight += weight;

			}

			gl_FragColor = vec4( accumColor / accumWeight, 1.0 );

		}
	`)}function $f(){return Zo("PMREMEquirectangularToCubemap",{envMap:{value:null}},`

		varying vec3 vWorldDirection;

		uniform sampler2D envMap;

		#include <common>

		void main() {

			// Average four subpixel samples to preserve small, bright features.
			vec3 direction = normalize( vWorldDirection );
			vec3 dx = dFdx( direction ) * 0.25;
			vec3 dy = dFdy( direction ) * 0.25;

			vec3 color = textureLod( envMap, equirectUv( normalize( direction - dx - dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction + dx - dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction - dx + dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction + dx + dy ) ), 0.0 ).rgb;
			gl_FragColor = vec4( color * 0.25, 1.0 );

		}
	`)}function Zf(){return Zo("PMREMCubemapToCubemap",{envMap:{value:null},flipEnvMap:{value:-1}},`

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float flipEnvMap;

		void main() {

			gl_FragColor = vec4( textureCube( envMap, vec3( flipEnvMap * vWorldDirection.x, vWorldDirection.yz ) ).rgb, 1.0 );

		}
	`)}function t_(n){let e=new WeakMap,t=new WeakMap,i=null;function s(u,f=!1){return u==null?null:f?o(u):r(u)}function r(u){if(u&&u.isTexture){let f=u.mapping;if(f===wl||f===Tl)if(e.has(u)){let p=e.get(u).texture;return a(p,u.mapping)}else{let p=u.image;if(p&&p.height>0){let v=new ys(p.height);return v.fromEquirectangularTexture(n,u),e.set(u,v),u.addEventListener("dispose",c),a(v.texture,u.mapping)}else return null}}return u}function o(u){if(u&&u.isTexture&&u.isPMREMTexture!==!0){let f=u.mapping,p=f===wl||f===Tl,v=f===Qs||f===Nr;if(p||v){let g=t.get(u),m=g!==void 0?g.texture.pmremVersion:0;if(u.isRenderTargetTexture&&u.pmremVersion!==m)return i===null&&(i=new Ur(n)),g=p?i.fromEquirectangular(u,g):i.fromCubemap(u,g),g.texture.pmremVersion=u.pmremVersion,t.set(u,g),g.texture;if(g!==void 0)return g.texture;{let _=u.image;return p&&_&&_.height>0||v&&_&&l(_)?(i===null&&(i=new Ur(n)),g=p?i.fromEquirectangular(u):i.fromCubemap(u),g.texture.pmremVersion=u.pmremVersion,t.set(u,g),u.addEventListener("dispose",h),g.texture):null}}}return u}function a(u,f){return f===wl?u.mapping=Qs:f===Tl&&(u.mapping=Nr),u}function l(u){let f=0,p=6;for(let v=0;v<p;v++)u[v]!==void 0&&f++;return f===p}function c(u){let f=u.target;f.removeEventListener("dispose",c);let p=e.get(f);p!==void 0&&(e.delete(f),p.dispose())}function h(u){let f=u.target;f.removeEventListener("dispose",h);let p=t.get(f);p!==void 0&&(t.delete(f),p.dispose())}function d(){e=new WeakMap,t=new WeakMap,i!==null&&(i.dispose(),i=null)}return{get:s,dispose:d}}function n_(n){let e={};function t(i){if(e[i]!==void 0)return e[i];let s=n.getExtension(i);return e[i]=s,s}return{has:function(i){return t(i)!==null},init:function(){t("EXT_color_buffer_float"),t("WEBGL_clip_cull_distance"),t("OES_texture_float_linear"),t("EXT_color_buffer_half_float"),t("WEBGL_multisampled_render_to_texture"),t("WEBGL_render_shared_exponent")},get:function(i){let s=t(i);return s===null&&Hs("WebGLRenderer: "+i+" extension not supported."),s}}}function i_(n,e,t,i){let s={},r=new WeakMap,o=new FinalizationRegistry(p=>delete s[p]);function a(p){l(p.target)}function l(p){p.index!==null&&e.remove(p.index);for(let g in p.attributes)e.remove(p.attributes[g]);p.removeEventListener("dispose",a),delete s[p.id],o.unregister(p);let v=r.get(p);v&&(e.remove(v),r.delete(p)),i.releaseStatesOfGeometry(p),p.isInstancedBufferGeometry===!0&&delete p._maxInstanceCount,t.memory.geometries--}function c(p,v){return s[v.id]!==void 0||(v.addEventListener("dispose",a),s[v.id]=new WeakRef(v),o.register(v,v.id,v),t.memory.geometries++),v}function h(p){let v=p.attributes;for(let g in v)e.update(v[g],n.ARRAY_BUFFER)}function d(p){let v=p.index,g=p.attributes.position,m=0;if(g===void 0)return;let _=v!==null?v.array.length:g.array.length/3-1,T=g.count>=65535?yo:_o,y=new T(Math.ceil(_/3)*6,1),A=y.array;if(v!==null){let x=v.array;m=v.version;for(let b=0,L=0;b<_;b+=3){let P=x[b+0],U=x[b+1],k=x[b+2];A[L++]=P,A[L++]=U,A[L++]=U,A[L++]=k,A[L++]=k,A[L++]=P}}else{m=g.version;for(let x=0,b=0;x<_;x+=3){let L=x+0,P=x+1,U=x+2;A[b++]=L,A[b++]=P,A[b++]=P,A[b++]=U,A[b++]=U,A[b++]=L}}y.version=m;let w=r.get(p);w&&e.remove(w),r.set(p,y)}function u(p){let v=r.get(p);if(v){let g=p.index;g!==null&&v.version<g.version&&d(p)}else d(p);return r.get(p)}function f(){for(let p in s){let v=s[p].deref();v!==void 0&&l(v)}}return{get:c,update:h,getWireframeAttribute:u,dispose:f}}function s_(n,e,t){let i;function s(d){i=d}let r,o;function a(d){r=d.type,o=d.bytesPerElement}function l(d,u){n.drawElements(i,u,r,d*o),t.update(u,i,1)}function c(d,u,f){f!==0&&(n.drawElementsInstanced(i,u,r,d*o,f),t.update(u,i,f))}function h(d,u,f){if(f===0)return;e.get("WEBGL_multi_draw").multiDrawElementsWEBGL(i,u,0,r,d,0,f);let v=0;for(let g=0;g<f;g++)v+=u[g];t.update(v,i,1)}this.setMode=s,this.setIndex=a,this.render=l,this.renderInstances=c,this.renderMultiDraw=h}function r_(n){let e={geometries:0,textures:0},t={frame:0,calls:0,triangles:0,points:0,lines:0};function i(r,o,a){switch(t.calls++,o){case n.TRIANGLES:t.triangles+=a*(r/3);break;case n.LINES:t.lines+=a*(r/2);break;case n.LINE_STRIP:t.lines+=a*(r-1);break;case n.LINE_LOOP:t.lines+=a*r;break;case n.POINTS:t.points+=a*r;break;default:je("WebGLInfo: Unknown draw mode:",o);break}}function s(){t.calls=0,t.triangles=0,t.points=0,t.lines=0}return{memory:e,render:t,programs:null,autoReset:!0,reset:s,update:i}}function o_(n,e,t){let i=new WeakMap,s=new ct;function r(o,a,l){let c=o.morphTargetInfluences,h=a.morphAttributes.position||a.morphAttributes.normal||a.morphAttributes.color,d=h!==void 0?h.length:0,u=i.get(a);if(u===void 0||u.count!==d){let L=function(){x.dispose(),i.delete(a),a.removeEventListener("dispose",L)};u!==void 0&&u.texture.dispose();let f=a.morphAttributes.position!==void 0,p=a.morphAttributes.normal!==void 0,v=a.morphAttributes.color!==void 0,g=a.morphAttributes.position||[],m=a.morphAttributes.normal||[],_=a.morphAttributes.color||[],T=0;f===!0&&(T=1),p===!0&&(T=2),v===!0&&(T=3);let y=a.attributes.position.count*T,A=1;y>e.maxTextureSize&&(A=Math.ceil(y/e.maxTextureSize),y=e.maxTextureSize);let w=new Float32Array(y*A*4*d),x=new xo(w,y,A,d);x.type=Hn,x.needsUpdate=!0;let b=T*4;for(let P=0;P<d;P++){let U=g[P],k=m[P],W=_[P],I=y*A*4*P;for(let X=0;X<U.count;X++){let J=X*b;f===!0&&(s.fromBufferAttribute(U,X),w[I+J+0]=s.x,w[I+J+1]=s.y,w[I+J+2]=s.z,w[I+J+3]=0),p===!0&&(s.fromBufferAttribute(k,X),w[I+J+4]=s.x,w[I+J+5]=s.y,w[I+J+6]=s.z,w[I+J+7]=0),v===!0&&(s.fromBufferAttribute(W,X),w[I+J+8]=s.x,w[I+J+9]=s.y,w[I+J+10]=s.z,w[I+J+11]=W.itemSize===4?s.w:1)}}u={count:d,texture:x,size:new ce(y,A)},i.set(a,u),a.addEventListener("dispose",L)}if(o.isInstancedMesh===!0&&o.morphTexture!==null)l.getUniforms().setValue(n,"morphTexture",o.morphTexture,t);else{let f=0;for(let v=0;v<c.length;v++)f+=c[v];let p=a.morphTargetsRelative?1:1-f;l.getUniforms().setValue(n,"morphTargetBaseInfluence",p),l.getUniforms().setValue(n,"morphTargetInfluences",c)}l.getUniforms().setValue(n,"morphTargetsTexture",u.texture,t),l.getUniforms().setValue(n,"morphTargetsTextureSize",u.size)}return{update:r}}function a_(n,e,t,i,s){let r=new WeakMap;function o(c){let h=s.render.frame,d=c.geometry,u=e.get(c,d);if(r.get(u)!==h&&(e.update(u),r.set(u,h)),c.isInstancedMesh&&(c.hasEventListener("dispose",l)===!1&&c.addEventListener("dispose",l),r.get(c)!==h&&(t.update(c.instanceMatrix,n.ARRAY_BUFFER),c.instanceColor!==null&&t.update(c.instanceColor,n.ARRAY_BUFFER),r.set(c,h))),c.isSkinnedMesh){let f=c.skeleton;r.get(f)!==h&&(f.update(),r.set(f,h))}return u}function a(){r=new WeakMap}function l(c){let h=c.target;h.removeEventListener("dispose",l),i.releaseStatesOfObject(h),t.remove(h.instanceMatrix),h.instanceColor!==null&&t.remove(h.instanceColor)}return{update:o,dispose:a}}var l_={[Do]:"LINEAR_TONE_MAPPING",[Fo]:"REINHARD_TONE_MAPPING",[Uo]:"CINEON_TONE_MAPPING",[Oo]:"ACES_FILMIC_TONE_MAPPING",[ko]:"AGX_TONE_MAPPING",[Ks]:"NEUTRAL_TONE_MAPPING",[Bo]:"CUSTOM_TONE_MAPPING"};function c_(n,e,t,i,s,r){let o=new sn(e,t,{type:n,depthBuffer:s,stencilBuffer:r,samples:i?4:0,storeMultisampledDepthBuffer:!1,storeMultisampledStencilBuffer:!1,resolveDepthBuffer:!1,resolveStencilBuffer:!1}),a=null,l=null,c=null,h=new ut;h.setAttribute("position",new ze([-1,3,0,-1,-1,0,3,-1,0],3)),h.setAttribute("uv",new ze([0,2,0,0,2,0],2));let d=new Pr({uniforms:{tDiffuse:{value:null}},vertexShader:`
			precision highp float;

			uniform mat4 modelViewMatrix;
			uniform mat4 projectionMatrix;

			attribute vec3 position;
			attribute vec2 uv;

			varying vec2 vUv;

			void main() {
				vUv = uv;
				gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
			}`,fragmentShader:`
			precision highp float;

			uniform sampler2D tDiffuse;

			varying vec2 vUv;

			#include <tonemapping_pars_fragment>
			#include <colorspace_pars_fragment>

			void main() {
				gl_FragColor = texture2D( tDiffuse, vUv );

				#ifdef LINEAR_TONE_MAPPING
					gl_FragColor.rgb = LinearToneMapping( gl_FragColor.rgb );
				#elif defined( REINHARD_TONE_MAPPING )
					gl_FragColor.rgb = ReinhardToneMapping( gl_FragColor.rgb );
				#elif defined( CINEON_TONE_MAPPING )
					gl_FragColor.rgb = CineonToneMapping( gl_FragColor.rgb );
				#elif defined( ACES_FILMIC_TONE_MAPPING )
					gl_FragColor.rgb = ACESFilmicToneMapping( gl_FragColor.rgb );
				#elif defined( AGX_TONE_MAPPING )
					gl_FragColor.rgb = AgXToneMapping( gl_FragColor.rgb );
				#elif defined( NEUTRAL_TONE_MAPPING )
					gl_FragColor.rgb = NeutralToneMapping( gl_FragColor.rgb );
				#elif defined( CUSTOM_TONE_MAPPING )
					gl_FragColor.rgb = CustomToneMapping( gl_FragColor.rgb );
				#endif

				#ifdef SRGB_TRANSFER
					gl_FragColor = sRGBTransferOETF( gl_FragColor );
				#endif
			}`,depthTest:!1,depthWrite:!1}),u=new me(h,d),f=new $s(-1,1,1,-1,0,1),p=null,v=null,g=!1,m,_=null,T=[],y=!1;this.setSize=function(A,w){o.setSize(A,w),a!==null&&a.setSize(A,w),l!==null&&l.setSize(A,w);for(let x=0;x<T.length;x++){let b=T[x];b.setSize&&b.setSize(A,w)}},this.setEffects=function(A){T=A,y=T.length>0&&T[0].isRenderPass===!0;let w=o.width,x=o.height;T.length>0&&a===null&&(a=new sn(w,x,{type:Qt,depthBuffer:!1,stencilBuffer:!1}),l=new sn(w,x,{type:Qt,depthBuffer:!1,stencilBuffer:!1}));let b=s===!0&&T.some(L=>L.needsDepthTexture===!0);b!==(o.depthTexture!==null)&&(b===!0&&c===null&&(c=new Wi(w,x),r===!0&&(c.format=Zi,c.type=er)),o.dispose(),o.depthTexture=b?c:null,o.resolveDepthBuffer=b,o.storeMultisampledDepthBuffer=b);for(let L=0;L<T.length;L++){let P=T[L];P.setSize&&P.setSize(w,x),b&&P.needsDepthTexture===!0&&P.setDepthTexture&&P.setDepthTexture(c)}},this.begin=function(A,w){if(g||A.toneMapping===jn&&T.length===0)return!1;if(_=w,w!==null){let x=w.width,b=w.height;(o.width!==x||o.height!==b)&&this.setSize(x,b)}return y===!1&&A.setRenderTarget(o),m=A.toneMapping,A.toneMapping=jn,!0},this.hasRenderPass=function(){return y},this.end=function(A,w){A.toneMapping=m,g=!0;let x=o,b=a;for(let L=0;L<T.length;L++){let P=T[L];P.enabled!==!1&&(P.render(A,b,x,w),P.needsSwap!==!1&&(x=b,b=b===a?l:a))}if(p!==A.outputColorSpace||v!==A.toneMapping){p=A.outputColorSpace,v=A.toneMapping,d.defines={},ht.getTransfer(p)===vt&&(d.defines.SRGB_TRANSFER="");let L=l_[v];L&&(d.defines[L]=""),d.needsUpdate=!0}d.uniforms.tDiffuse.value=x.texture,A.setRenderTarget(_),A.render(u,f),_=null,g=!1},this.isCompositing=function(){return g},this.dispose=function(){o.dispose(),a!==null&&a.dispose(),l!==null&&l.dispose(),h.dispose(),d.dispose()}}var vp=new Ln,_p=new Wi(1,1),yp=new Eo(1),Mp=new xo,bp=new el,Sp=new So,jf=[],Kf=[],Qf=new Float32Array(16),ep=new Float32Array(9),tp=new Float32Array(4);function Or(n,e,t){let i=n[0];if(i<=0||i>0)return n;let s=e*t,r=jf[s];if(r===void 0&&(r=new Float32Array(s),jf[s]=r),e!==0){i.toArray(r,0);for(let o=1,a=0;o!==e;++o)a+=t,n[o].toArray(r,a)}return r}function rn(n,e){if(n.length!==e.length)return!1;for(let t=0,i=n.length;t<i;t++)if(n[t]!==e[t])return!1;return!0}function on(n,e){for(let t=0,i=e.length;t<i;t++)n[t]=e[t]}function mc(n,e){let t=Kf[e];t===void 0&&(t=new Int32Array(e),Kf[e]=t);for(let i=0;i!==e;++i)t[i]=n.allocateTextureUnit();return t}function h_(n,e){let t=this.cache;t[0]!==e&&(n.uniform1f(this.addr,e),t[0]=e)}function u_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(n.uniform2f(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(rn(t,e))return;n.uniform2fv(this.addr,e),on(t,e)}}function d_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(n.uniform3f(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else if(e.r!==void 0)(t[0]!==e.r||t[1]!==e.g||t[2]!==e.b)&&(n.uniform3f(this.addr,e.r,e.g,e.b),t[0]=e.r,t[1]=e.g,t[2]=e.b);else{if(rn(t,e))return;n.uniform3fv(this.addr,e),on(t,e)}}function f_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(n.uniform4f(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(rn(t,e))return;n.uniform4fv(this.addr,e),on(t,e)}}function p_(n,e){let t=this.cache,i=e.elements;if(i===void 0){if(rn(t,e))return;n.uniformMatrix2fv(this.addr,!1,e),on(t,e)}else{if(rn(t,i))return;tp.set(i),n.uniformMatrix2fv(this.addr,!1,tp),on(t,i)}}function m_(n,e){let t=this.cache,i=e.elements;if(i===void 0){if(rn(t,e))return;n.uniformMatrix3fv(this.addr,!1,e),on(t,e)}else{if(rn(t,i))return;ep.set(i),n.uniformMatrix3fv(this.addr,!1,ep),on(t,i)}}function g_(n,e){let t=this.cache,i=e.elements;if(i===void 0){if(rn(t,e))return;n.uniformMatrix4fv(this.addr,!1,e),on(t,e)}else{if(rn(t,i))return;Qf.set(i),n.uniformMatrix4fv(this.addr,!1,Qf),on(t,i)}}function x_(n,e){let t=this.cache;t[0]!==e&&(n.uniform1i(this.addr,e),t[0]=e)}function v_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(n.uniform2i(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(rn(t,e))return;n.uniform2iv(this.addr,e),on(t,e)}}function __(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(n.uniform3i(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else{if(rn(t,e))return;n.uniform3iv(this.addr,e),on(t,e)}}function y_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(n.uniform4i(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(rn(t,e))return;n.uniform4iv(this.addr,e),on(t,e)}}function M_(n,e){let t=this.cache;t[0]!==e&&(n.uniform1ui(this.addr,e),t[0]=e)}function b_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(n.uniform2ui(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(rn(t,e))return;n.uniform2uiv(this.addr,e),on(t,e)}}function S_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(n.uniform3ui(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else{if(rn(t,e))return;n.uniform3uiv(this.addr,e),on(t,e)}}function E_(n,e){let t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(n.uniform4ui(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(rn(t,e))return;n.uniform4uiv(this.addr,e),on(t,e)}}function gc(n){return n.version===0&&(n.compareFunction=$h,n.needsUpdate=!0),n}function w_(n,e,t){let i=this.cache,s=t.allocateTextureUnit();i[0]!==s&&(n.uniform1i(this.addr,s),i[0]=s);let r;this.type===n.SAMPLER_2D_SHADOW?r=gc(_p):r=vp,t.setTexture2D(e||r,s)}function T_(n,e,t){let i=this.cache,s=t.allocateTextureUnit();i[0]!==s&&(n.uniform1i(this.addr,s),i[0]=s),t.setTexture3D(e||bp,s)}function A_(n,e,t){let i=this.cache,s=t.allocateTextureUnit();i[0]!==s&&(n.uniform1i(this.addr,s),i[0]=s);let r;this.type===n.SAMPLER_CUBE_SHADOW?r=gc(yp):r=Sp,t.setTextureCube(e||r,s)}function R_(n,e,t){let i=this.cache,s=t.allocateTextureUnit();i[0]!==s&&(n.uniform1i(this.addr,s),i[0]=s),t.setTexture2DArray(e||Mp,s)}function C_(n){switch(n){case 5126:return h_;case 35664:return u_;case 35665:return d_;case 35666:return f_;case 35674:return p_;case 35675:return m_;case 35676:return g_;case 5124:case 35670:return x_;case 35667:case 35671:return v_;case 35668:case 35672:return __;case 35669:case 35673:return y_;case 5125:return M_;case 36294:return b_;case 36295:return S_;case 36296:return E_;case 35678:case 36198:case 36298:case 36306:case 35682:return w_;case 35679:case 36299:case 36307:return T_;case 35680:case 36300:case 36308:case 36293:return A_;case 36289:case 36303:case 36311:case 36292:return R_}}function P_(n,e){n.uniform1fv(this.addr,e)}function I_(n,e){let t=Or(e,this.size,2);n.uniform2fv(this.addr,t)}function L_(n,e){let t=Or(e,this.size,3);n.uniform3fv(this.addr,t)}function N_(n,e){let t=Or(e,this.size,4);n.uniform4fv(this.addr,t)}function D_(n,e){let t=Or(e,this.size,4);n.uniformMatrix2fv(this.addr,!1,t)}function F_(n,e){let t=Or(e,this.size,9);n.uniformMatrix3fv(this.addr,!1,t)}function U_(n,e){let t=Or(e,this.size,16);n.uniformMatrix4fv(this.addr,!1,t)}function O_(n,e){n.uniform1iv(this.addr,e)}function B_(n,e){n.uniform2iv(this.addr,e)}function k_(n,e){n.uniform3iv(this.addr,e)}function z_(n,e){n.uniform4iv(this.addr,e)}function H_(n,e){n.uniform1uiv(this.addr,e)}function V_(n,e){n.uniform2uiv(this.addr,e)}function G_(n,e){n.uniform3uiv(this.addr,e)}function W_(n,e){n.uniform4uiv(this.addr,e)}function X_(n,e,t){let i=this.cache,s=e.length,r=mc(t,s);rn(i,r)||(n.uniform1iv(this.addr,r),on(i,r));let o;this.type===n.SAMPLER_2D_SHADOW?o=gc(_p):o=vp;for(let a=0;a!==s;++a)t.setTexture2D(e[a]||o,r[a])}function q_(n,e,t){let i=this.cache,s=e.length,r=mc(t,s);rn(i,r)||(n.uniform1iv(this.addr,r),on(i,r));for(let o=0;o!==s;++o)t.setTexture3D(e[o]||bp,r[o])}function Y_(n,e,t){let i=this.cache,s=e.length,r=mc(t,s);rn(i,r)||(n.uniform1iv(this.addr,r),on(i,r));let o;this.type===n.SAMPLER_CUBE_SHADOW?o=gc(yp):o=Sp;for(let a=0;a!==s;++a)t.setTextureCube(e[a]||o,r[a])}function J_(n,e,t){let i=this.cache,s=e.length,r=mc(t,s);rn(i,r)||(n.uniform1iv(this.addr,r),on(i,r));for(let o=0;o!==s;++o)t.setTexture2DArray(e[o]||Mp,r[o])}function $_(n){switch(n){case 5126:return P_;case 35664:return I_;case 35665:return L_;case 35666:return N_;case 35674:return D_;case 35675:return F_;case 35676:return U_;case 5124:case 35670:return O_;case 35667:case 35671:return B_;case 35668:case 35672:return k_;case 35669:case 35673:return z_;case 5125:return H_;case 36294:return V_;case 36295:return G_;case 36296:return W_;case 35678:case 36198:case 36298:case 36306:case 35682:return X_;case 35679:case 36299:case 36307:return q_;case 35680:case 36300:case 36308:case 36293:return Y_;case 36289:case 36303:case 36311:case 36292:return J_}}var au=class{constructor(e,t,i){this.id=e,this.addr=i,this.cache=[],this.type=t.type,this.setValue=C_(t.type)}},lu=class{constructor(e,t,i){this.id=e,this.addr=i,this.cache=[],this.type=t.type,this.size=t.size,this.setValue=$_(t.type)}},cu=class{constructor(e){this.id=e,this.seq=[],this.map={}}setValue(e,t,i){let s=this.seq;for(let r=0,o=s.length;r!==o;++r){let a=s[r];a.setValue(e,t[a.id],i)}}},ru=/(\w+)(\])?(\[|\.)?/g;function np(n,e){n.seq.push(e),n.map[e.id]=e}function Z_(n,e,t){let i=n.name,s=i.length;for(ru.lastIndex=0;;){let r=ru.exec(i),o=ru.lastIndex,a=r[1],l=r[2]==="]",c=r[3];if(l&&(a=a|0),c===void 0||c==="["&&o+2===s){np(t,c===void 0?new au(a,n,e):new lu(a,n,e));break}else{let d=t.map[a];d===void 0&&(d=new cu(a),np(t,d)),t=d}}}var Fr=class{constructor(e,t){this.seq=[],this.map={};let i=e.getProgramParameter(t,e.ACTIVE_UNIFORMS);for(let o=0;o<i;++o){let a=e.getActiveUniform(t,o),l=e.getUniformLocation(t,a.name);Z_(a,l,this)}let s=[],r=[];for(let o of this.seq)o.type===e.SAMPLER_2D_SHADOW||o.type===e.SAMPLER_CUBE_SHADOW||o.type===e.SAMPLER_2D_ARRAY_SHADOW?s.push(o):r.push(o);s.length>0&&(this.seq=s.concat(r))}setValue(e,t,i,s){let r=this.map[t];r!==void 0&&r.setValue(e,i,s)}setOptional(e,t,i){let s=t[i];s!==void 0&&this.setValue(e,i,s)}static upload(e,t,i,s){for(let r=0,o=t.length;r!==o;++r){let a=t[r],l=i[a.id];l.needsUpdate!==!1&&a.setValue(e,l.value,s)}}static seqWithValue(e,t){let i=[];for(let s=0,r=e.length;s!==r;++s){let o=e[s];o.id in t&&i.push(o)}return i}};function ip(n,e,t){let i=n.createShader(e);return n.shaderSource(i,t),n.compileShader(i),i}var j_=37297,K_=0;function Q_(n,e){let t=n.split(`
`),i=[],s=Math.max(e-6,0),r=Math.min(e+6,t.length);for(let o=s;o<r;o++){let a=o+1;i.push(`${a===e?">":" "} ${a}: ${t[o]}`)}return i.join(`
`)}var sp=new Ye;function ey(n){ht._getMatrix(sp,ht.workingColorSpace,n);let e=`mat3( ${sp.elements.map(t=>t.toFixed(4))} )`;switch(ht.getTransfer(n)){case po:return[e,"LinearTransferOETF"];case vt:return[e,"sRGBTransferOETF"];default:return qe("WebGLProgram: Unsupported color space: ",n),[e,"LinearTransferOETF"]}}function rp(n,e,t){let i=n.getShaderParameter(e,n.COMPILE_STATUS),r=(n.getShaderInfoLog(e)||"").trim();if(i&&r==="")return"";let o=/ERROR: 0:(\d+)/.exec(r);if(o){let a=parseInt(o[1]);return t.toUpperCase()+`

`+r+`

`+Q_(n.getShaderSource(e),a)}else return r}function ty(n,e){let t=ey(e);return[`vec4 ${n}( vec4 value ) {`,`	return ${t[1]}( vec4( ${t[0]} * value.rgb, value.a ) );`,"}"].join(`
`)}var ny={[Do]:"Linear",[Fo]:"Reinhard",[Uo]:"Cineon",[Oo]:"ACESFilmic",[ko]:"AgX",[Ks]:"Neutral",[Bo]:"Custom"};function iy(n,e){let t=ny[e];return t===void 0?(qe("WebGLProgram: Unsupported toneMapping:",e),"vec3 "+n+"( vec3 color ) { return LinearToneMapping( color ); }"):"vec3 "+n+"( vec3 color ) { return "+t+"ToneMapping( color ); }"}var fc=new M;function sy(){ht.getLuminanceCoefficients(fc);let n=fc.x.toFixed(4),e=fc.y.toFixed(4),t=fc.z.toFixed(4);return["float luminance( const in vec3 rgb ) {",`	const vec3 weights = vec3( ${n}, ${e}, ${t} );`,"	return dot( weights, rgb );","}"].join(`
`)}function ry(n){return[n.extensionClipCullDistance?"#extension GL_ANGLE_clip_cull_distance : require":"",n.extensionMultiDraw?"#extension GL_ANGLE_multi_draw : require":""].filter($o).join(`
`)}function oy(n){let e=[];for(let t in n){let i=n[t];i!==!1&&e.push("#define "+t+" "+i)}return e.join(`
`)}function ay(n,e){let t={},i=n.getProgramParameter(e,n.ACTIVE_ATTRIBUTES);for(let s=0;s<i;s++){let r=n.getActiveAttrib(e,s),o=r.name,a=1;r.type===n.FLOAT_MAT2&&(a=2),r.type===n.FLOAT_MAT3&&(a=3),r.type===n.FLOAT_MAT4&&(a=4),t[o]={type:r.type,location:n.getAttribLocation(e,o),locationSize:a}}return t}function $o(n){return n!==""}function op(n,e){let t=e.numSpotLightShadows+e.numSpotLightMaps-e.numSpotLightShadowsWithMaps;return n.replace(/NUM_SUN_LIGHTS/g,e.numSunLights).replace(/NUM_DIR_LIGHTS/g,e.numDirLights).replace(/NUM_SPOT_LIGHTS/g,e.numSpotLights).replace(/NUM_SPOT_LIGHT_MAPS/g,e.numSpotLightMaps).replace(/NUM_SPOT_LIGHT_COORDS/g,t).replace(/NUM_RECT_AREA_LIGHTS/g,e.numRectAreaLights).replace(/NUM_POINT_LIGHTS/g,e.numPointLights).replace(/NUM_HEMI_LIGHTS/g,e.numHemiLights).replace(/NUM_SUN_LIGHT_SHADOWS/g,e.numSunLightShadows).replace(/NUM_DIR_LIGHT_SHADOWS/g,e.numDirLightShadows).replace(/NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS/g,e.numSpotLightShadowsWithMaps).replace(/NUM_SPOT_LIGHT_SHADOWS/g,e.numSpotLightShadows).replace(/NUM_POINT_LIGHT_SHADOWS/g,e.numPointLightShadows).replace(/NUM_LIGHT_PROBE_GRIDS/g,e.numLightProbeGrids)}function ap(n,e){return n.replace(/NUM_CLIPPING_PLANES/g,e.numClippingPlanes).replace(/UNION_CLIPPING_PLANES/g,e.numClippingPlanes-e.numClipIntersection)}var ly=/^[ \t]*#include +<([\w\d./]+)>/gm;function hu(n){return n.replace(ly,cy)}function cy(n,e){let t=ot[e];if(t===void 0)throw new Error("THREE.WebGLProgram: Can not resolve #include <"+e+">");return hu(t)}var hy=/#pragma unroll_loop_start\s+for\s*\(\s*int\s+i\s*=\s*(\d+)\s*;\s*i\s*<\s*(\d+)\s*;\s*i\s*\+\+\s*\)\s*{([\s\S]+?)}\s+#pragma unroll_loop_end/g;function lp(n){return n.replace(hy,uy)}function uy(n,e,t,i){let s="";for(let r=parseInt(e);r<parseInt(t);r++)s+=i.replace(/\[\s*i\s*\]/g,"[ "+r+" ]").replace(/UNROLLED_LOOP_INDEX/g,r);return s}function cp(n){let e=`precision ${n.precision} float;
	precision ${n.precision} int;
	precision ${n.precision} sampler2D;
	precision ${n.precision} samplerCube;
	precision ${n.precision} sampler3D;
	precision ${n.precision} sampler2DArray;
	precision ${n.precision} sampler2DShadow;
	precision ${n.precision} samplerCubeShadow;
	precision ${n.precision} sampler2DArrayShadow;
	precision ${n.precision} isampler2D;
	precision ${n.precision} isampler3D;
	precision ${n.precision} isamplerCube;
	precision ${n.precision} isampler2DArray;
	precision ${n.precision} usampler2D;
	precision ${n.precision} usampler3D;
	precision ${n.precision} usamplerCube;
	precision ${n.precision} usampler2DArray;
	`;return n.precision==="highp"?e+=`
#define HIGH_PRECISION`:n.precision==="mediump"?e+=`
#define MEDIUM_PRECISION`:n.precision==="lowp"&&(e+=`
#define LOW_PRECISION`),e}var dy={[Zs]:"SHADOWMAP_TYPE_PCF",[Lr]:"SHADOWMAP_TYPE_VSM"};function fy(n){return dy[n.shadowMapType]||"SHADOWMAP_TYPE_BASIC"}var py={[Nr]:"ENVMAP_MODE_REFRACTION"};function my(n){return n.envMap===!1?"ENVMAP_MODE_REFLECTION":py[n.envMapMode]||"ENVMAP_MODE_REFLECTION"}var gy={[kh]:"ENVMAP_BLENDING_MULTIPLY",[Af]:"ENVMAP_BLENDING_MIX",[Rf]:"ENVMAP_BLENDING_ADD"};function xy(n){return n.envMap===!1?"ENVMAP_BLENDING_NONE":gy[n.combine]||"ENVMAP_BLENDING_NONE"}function vy(n,e,t,i){let s=n.getContext(),r=t.defines,o=t.vertexShader,a=t.fragmentShader,l=fy(t),c=t.envMapPMREM===!0?"ENVMAP_TYPE_PMREM":"ENVMAP_TYPE_CUBE",h=my(t),d=xy(t),u=ry(t),f=oy(r),p=s.createProgram(),v,g,m=t.glslVersion?"#version "+t.glslVersion+`
`:"";t.isRawShaderMaterial?(v=["#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,f].filter($o).join(`
`),v.length>0&&(v+=`
`),g=["#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,f].filter($o).join(`
`),g.length>0&&(g+=`
`)):(v=[cp(t),"#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,f,t.extensionClipCullDistance?"#define USE_CLIP_DISTANCE":"",t.batching?"#define USE_BATCHING":"",t.batchingColor?"#define USE_BATCHING_COLOR":"",t.instancing?"#define USE_INSTANCING":"",t.instancingColor?"#define USE_INSTANCING_COLOR":"",t.instancingMorph?"#define USE_INSTANCING_MORPH":"",t.useFog&&t.fog?"#define USE_FOG":"",t.useFog&&t.fogExp2?"#define FOG_EXP2":"",t.map?"#define USE_MAP":"",t.envMap?"#define USE_ENVMAP":"",t.envMap?"#define "+h:"",t.lightMap?"#define USE_LIGHTMAP":"",t.aoMap?"#define USE_AOMAP":"",t.bumpMap?"#define USE_BUMPMAP":"",t.normalMap?"#define USE_NORMALMAP":"",t.normalMapObjectSpace?"#define USE_NORMALMAP_OBJECTSPACE":"",t.normalMapTangentSpace?"#define USE_NORMALMAP_TANGENTSPACE":"",t.displacementMap?"#define USE_DISPLACEMENTMAP":"",t.emissiveMap?"#define USE_EMISSIVEMAP":"",t.anisotropy?"#define USE_ANISOTROPY":"",t.anisotropyMap?"#define USE_ANISOTROPYMAP":"",t.clearcoatMap?"#define USE_CLEARCOATMAP":"",t.clearcoatRoughnessMap?"#define USE_CLEARCOAT_ROUGHNESSMAP":"",t.clearcoatNormalMap?"#define USE_CLEARCOAT_NORMALMAP":"",t.diffuseRoughnessMap?"#define USE_DIFFUSE_ROUGHNESSMAP":"",t.iridescenceMap?"#define USE_IRIDESCENCEMAP":"",t.iridescenceThicknessMap?"#define USE_IRIDESCENCE_THICKNESSMAP":"",t.specularMap?"#define USE_SPECULARMAP":"",t.specularColorMap?"#define USE_SPECULAR_COLORMAP":"",t.specularIntensityMap?"#define USE_SPECULAR_INTENSITYMAP":"",t.roughnessMap?"#define USE_ROUGHNESSMAP":"",t.metalnessMap?"#define USE_METALNESSMAP":"",t.alphaMap?"#define USE_ALPHAMAP":"",t.alphaHash?"#define USE_ALPHAHASH":"",t.transmission?"#define USE_TRANSMISSION":"",t.transmissionMap?"#define USE_TRANSMISSIONMAP":"",t.thicknessMap?"#define USE_THICKNESSMAP":"",t.sheenColorMap?"#define USE_SHEEN_COLORMAP":"",t.sheenRoughnessMap?"#define USE_SHEEN_ROUGHNESSMAP":"",t.mapUv?"#define MAP_UV "+t.mapUv:"",t.alphaMapUv?"#define ALPHAMAP_UV "+t.alphaMapUv:"",t.lightMapUv?"#define LIGHTMAP_UV "+t.lightMapUv:"",t.aoMapUv?"#define AOMAP_UV "+t.aoMapUv:"",t.emissiveMapUv?"#define EMISSIVEMAP_UV "+t.emissiveMapUv:"",t.bumpMapUv?"#define BUMPMAP_UV "+t.bumpMapUv:"",t.normalMapUv?"#define NORMALMAP_UV "+t.normalMapUv:"",t.displacementMapUv?"#define DISPLACEMENTMAP_UV "+t.displacementMapUv:"",t.metalnessMapUv?"#define METALNESSMAP_UV "+t.metalnessMapUv:"",t.roughnessMapUv?"#define ROUGHNESSMAP_UV "+t.roughnessMapUv:"",t.anisotropyMapUv?"#define ANISOTROPYMAP_UV "+t.anisotropyMapUv:"",t.clearcoatMapUv?"#define CLEARCOATMAP_UV "+t.clearcoatMapUv:"",t.clearcoatNormalMapUv?"#define CLEARCOAT_NORMALMAP_UV "+t.clearcoatNormalMapUv:"",t.clearcoatRoughnessMapUv?"#define CLEARCOAT_ROUGHNESSMAP_UV "+t.clearcoatRoughnessMapUv:"",t.diffuseRoughnessMapUv?"#define DIFFUSE_ROUGHNESSMAP_UV "+t.diffuseRoughnessMapUv:"",t.iridescenceMapUv?"#define IRIDESCENCEMAP_UV "+t.iridescenceMapUv:"",t.iridescenceThicknessMapUv?"#define IRIDESCENCE_THICKNESSMAP_UV "+t.iridescenceThicknessMapUv:"",t.sheenColorMapUv?"#define SHEEN_COLORMAP_UV "+t.sheenColorMapUv:"",t.sheenRoughnessMapUv?"#define SHEEN_ROUGHNESSMAP_UV "+t.sheenRoughnessMapUv:"",t.specularMapUv?"#define SPECULARMAP_UV "+t.specularMapUv:"",t.specularColorMapUv?"#define SPECULAR_COLORMAP_UV "+t.specularColorMapUv:"",t.specularIntensityMapUv?"#define SPECULAR_INTENSITYMAP_UV "+t.specularIntensityMapUv:"",t.transmissionMapUv?"#define TRANSMISSIONMAP_UV "+t.transmissionMapUv:"",t.thicknessMapUv?"#define THICKNESSMAP_UV "+t.thicknessMapUv:"",t.vertexTangents&&t.flatShading===!1?"#define USE_TANGENT":"",t.vertexNormals?"#define HAS_NORMAL":"",t.vertexColors?"#define USE_COLOR":"",t.vertexAlphas?"#define USE_COLOR_ALPHA":"",t.vertexUv1s?"#define USE_UV1":"",t.vertexUv2s?"#define USE_UV2":"",t.vertexUv3s?"#define USE_UV3":"",t.pointsUvs?"#define USE_POINTS_UV":"",t.flatShading?"#define FLAT_SHADED":"",t.skinning?"#define USE_SKINNING":"",t.morphTargets?"#define USE_MORPHTARGETS":"",t.morphNormals&&t.flatShading===!1?"#define USE_MORPHNORMALS":"",t.morphColors?"#define USE_MORPHCOLORS":"",t.morphTargetsCount>0?"#define MORPHTARGETS_TEXTURE_STRIDE "+t.morphTextureStride:"",t.morphTargetsCount>0?"#define MORPHTARGETS_COUNT "+t.morphTargetsCount:"",t.doubleSided?"#define DOUBLE_SIDED":"",t.flipSided?"#define FLIP_SIDED":"",t.shadowMapEnabled?"#define USE_SHADOWMAP":"",t.shadowMapEnabled?"#define "+l:"",t.sizeAttenuation?"#define USE_SIZEATTENUATION":"",t.numLightProbes>0?"#define USE_LIGHT_PROBES":"",t.logarithmicDepthBuffer?"#define USE_LOGARITHMIC_DEPTH_BUFFER":"",t.reversedDepthBuffer?"#define USE_REVERSED_DEPTH_BUFFER":"","uniform mat4 modelMatrix;","uniform mat4 modelViewMatrix;","uniform mat4 projectionMatrix;","uniform mat4 viewMatrix;","uniform mat3 normalMatrix;","uniform vec3 cameraPosition;","uniform bool isOrthographic;","#ifdef USE_INSTANCING","	attribute mat4 instanceMatrix;","#endif","#ifdef USE_INSTANCING_COLOR","	attribute vec3 instanceColor;","#endif","#ifdef USE_INSTANCING_MORPH","	uniform sampler2D morphTexture;","#endif","attribute vec3 position;","attribute vec3 normal;","attribute vec2 uv;","#ifdef USE_UV1","	attribute vec2 uv1;","#endif","#ifdef USE_UV2","	attribute vec2 uv2;","#endif","#ifdef USE_UV3","	attribute vec2 uv3;","#endif","#ifdef USE_TANGENT","	attribute vec4 tangent;","#endif","#if defined( USE_COLOR_ALPHA )","	attribute vec4 color;","#elif defined( USE_COLOR )","	attribute vec3 color;","#endif","#ifdef USE_SKINNING","	attribute vec4 skinIndex;","	attribute vec4 skinWeight;","#endif",`
`].filter($o).join(`
`),g=[cp(t),"#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,f,t.useFog&&t.fog?"#define USE_FOG":"",t.useFog&&t.fogExp2?"#define FOG_EXP2":"",t.alphaToCoverage?"#define ALPHA_TO_COVERAGE":"",t.map?"#define USE_MAP":"",t.matcap?"#define USE_MATCAP":"",t.envMap?"#define USE_ENVMAP":"",t.envMap?"#define "+c:"",t.envMap?"#define "+h:"",t.envMap?"#define "+d:"",t.envMapPMREM?"#define ENVMAP_MAX_LOD "+t.envMapMaxLod+".0":"",t.envMapPMREM?"#define ENVMAP_SIZE "+t.envMapSize+".0":"",t.lightMap?"#define USE_LIGHTMAP":"",t.aoMap?"#define USE_AOMAP":"",t.bumpMap?"#define USE_BUMPMAP":"",t.normalMap?"#define USE_NORMALMAP":"",t.normalMapObjectSpace?"#define USE_NORMALMAP_OBJECTSPACE":"",t.normalMapTangentSpace?"#define USE_NORMALMAP_TANGENTSPACE":"",t.packedNormalMap?"#define USE_PACKED_NORMALMAP":"",t.emissiveMap?"#define USE_EMISSIVEMAP":"",t.anisotropy?"#define USE_ANISOTROPY":"",t.anisotropyMap?"#define USE_ANISOTROPYMAP":"",t.clearcoat?"#define USE_CLEARCOAT":"",t.clearcoatMap?"#define USE_CLEARCOATMAP":"",t.clearcoatRoughnessMap?"#define USE_CLEARCOAT_ROUGHNESSMAP":"",t.clearcoatNormalMap?"#define USE_CLEARCOAT_NORMALMAP":"",t.diffuseRoughness?"#define USE_DIFFUSE_ROUGHNESS":"",t.diffuseRoughnessMap?"#define USE_DIFFUSE_ROUGHNESSMAP":"",t.dispersion?"#define USE_DISPERSION":"",t.retroreflection?"#define USE_RETROREFLECTION":"",t.iridescence?"#define USE_IRIDESCENCE":"",t.iridescenceMap?"#define USE_IRIDESCENCEMAP":"",t.iridescenceThicknessMap?"#define USE_IRIDESCENCE_THICKNESSMAP":"",t.specularMap?"#define USE_SPECULARMAP":"",t.specularColorMap?"#define USE_SPECULAR_COLORMAP":"",t.specularIntensityMap?"#define USE_SPECULAR_INTENSITYMAP":"",t.roughnessMap?"#define USE_ROUGHNESSMAP":"",t.metalnessMap?"#define USE_METALNESSMAP":"",t.alphaMap?"#define USE_ALPHAMAP":"",t.alphaTest?"#define USE_ALPHATEST":"",t.alphaHash?"#define USE_ALPHAHASH":"",t.sheen?"#define USE_SHEEN":"",t.sheenColorMap?"#define USE_SHEEN_COLORMAP":"",t.sheenRoughnessMap?"#define USE_SHEEN_ROUGHNESSMAP":"",t.transmission?"#define USE_TRANSMISSION":"",t.transmissionMap?"#define USE_TRANSMISSIONMAP":"",t.thicknessMap?"#define USE_THICKNESSMAP":"",t.vertexTangents&&t.flatShading===!1?"#define USE_TANGENT":"",t.vertexColors||t.instancingColor?"#define USE_COLOR":"",t.vertexAlphas||t.batchingColor?"#define USE_COLOR_ALPHA":"",t.vertexUv1s?"#define USE_UV1":"",t.vertexUv2s?"#define USE_UV2":"",t.vertexUv3s?"#define USE_UV3":"",t.pointsUvs?"#define USE_POINTS_UV":"",t.gradientMap?"#define USE_GRADIENTMAP":"",t.flatShading?"#define FLAT_SHADED":"",t.doubleSided?"#define DOUBLE_SIDED":"",t.flipSided?"#define FLIP_SIDED":"",t.shadowMapEnabled?"#define USE_SHADOWMAP":"",t.shadowMapEnabled?"#define "+l:"",t.premultipliedAlpha?"#define PREMULTIPLIED_ALPHA":"",t.numLightProbes>0?"#define USE_LIGHT_PROBES":"",t.decodeVideoTexture?"#define DECODE_VIDEO_TEXTURE":"",t.decodeVideoTextureEmissive?"#define DECODE_VIDEO_TEXTURE_EMISSIVE":"",t.logarithmicDepthBuffer?"#define USE_LOGARITHMIC_DEPTH_BUFFER":"",t.reversedDepthBuffer?"#define USE_REVERSED_DEPTH_BUFFER":"","uniform mat4 viewMatrix;","uniform vec3 cameraPosition;","uniform bool isOrthographic;",t.toneMapping!==jn?"#define TONE_MAPPING":"",t.toneMapping!==jn?ot.tonemapping_pars_fragment:"",t.toneMapping!==jn?iy("toneMapping",t.toneMapping):"",t.dithering?"#define DITHERING":"",t.opaque?"#define OPAQUE":"",ot.colorspace_pars_fragment,ty("linearToOutputTexel",t.outputColorSpace),sy(),t.useDepthPacking?"#define DEPTH_PACKING "+t.depthPacking:"",`
`].filter($o).join(`
`)),o=hu(o),o=op(o,t),o=ap(o,t),a=hu(a),a=op(a,t),a=ap(a,t),o=lp(o),a=lp(a),t.isRawShaderMaterial!==!0&&(m=`#version 300 es
`,v=[u,"#define attribute in","#define varying out","#define texture2D texture"].join(`
`)+`
`+v,g=["#define varying in",t.glslVersion===jh?"":"layout(location = 0) out highp vec4 pc_fragColor;",t.glslVersion===jh?"":"#define gl_FragColor pc_fragColor","#define gl_FragDepthEXT gl_FragDepth","#define texture2D texture","#define textureCube texture","#define texture2DProj textureProj","#define texture2DLodEXT textureLod","#define texture2DProjLodEXT textureProjLod","#define textureCubeLodEXT textureLod","#define texture2DGradEXT textureGrad","#define texture2DProjGradEXT textureProjGrad","#define textureCubeGradEXT textureGrad"].join(`
`)+`
`+g);let _=m+v+o,T=m+g+a,y=ip(s,s.VERTEX_SHADER,_),A=ip(s,s.FRAGMENT_SHADER,T);s.attachShader(p,y),s.attachShader(p,A),t.index0AttributeName!==void 0?s.bindAttribLocation(p,0,t.index0AttributeName):t.hasPositionAttribute===!0&&s.bindAttribLocation(p,0,"position"),s.linkProgram(p);function w(P){if(n.debug.checkShaderErrors){let U=s.getProgramInfoLog(p)||"",k=s.getShaderInfoLog(y)||"",W=s.getShaderInfoLog(A)||"",I=U.trim(),X=k.trim(),J=W.trim(),q=!0,re=!0;if(s.getProgramParameter(p,s.LINK_STATUS)===!1)if(q=!1,typeof n.debug.onShaderError=="function")n.debug.onShaderError(s,p,y,A);else{let Z=rp(s,y,"vertex"),ne=rp(s,A,"fragment");je("WebGLProgram: Shader Error "+s.getError()+" - VALIDATE_STATUS "+s.getProgramParameter(p,s.VALIDATE_STATUS)+`

Material Name: `+P.name+`
Material Type: `+P.type+`

Program Info Log: `+I+`
`+Z+`
`+ne)}else I!==""?qe("WebGLProgram: Program Info Log:",I):(X===""||J==="")&&(re=!1);re&&(P.diagnostics={runnable:q,programLog:I,vertexShader:{log:X,prefix:v},fragmentShader:{log:J,prefix:g}})}s.deleteShader(y),s.deleteShader(A),x=new Fr(s,p),b=ay(s,p)}let x;this.getUniforms=function(){return x===void 0&&w(this),x};let b;this.getAttributes=function(){return b===void 0&&w(this),b};let L=t.rendererExtensionParallelShaderCompile===!1;return this.isReady=function(){return L===!1&&(L=s.getProgramParameter(p,j_)),L},this.destroy=function(){i.releaseStatesOfProgram(this),s.deleteProgram(p),this.program=void 0},this.type=t.shaderType,this.name=t.shaderName,this.id=K_++,this.cacheKey=e,this.usedTimes=1,this.program=p,this.vertexShader=y,this.fragmentShader=A,this}var _y=0,uu=class{constructor(){this.shaderCache=new Map,this.materialCache=new Map}update(e,t,i){let s=this._getShaderCacheForMaterial(e);return s.has(t)===!1&&(s.add(t),t.usedTimes++),s.has(i)===!1&&(s.add(i),i.usedTimes++),this}remove(e){let t=this.materialCache.get(e);for(let i of t)i.usedTimes--,i.usedTimes===0&&this.shaderCache.delete(i.code);return this.materialCache.delete(e),this}getVertexShaderStage(e){return this._getShaderStage(e.vertexShader)}getFragmentShaderStage(e){return this._getShaderStage(e.fragmentShader)}dispose(){this.shaderCache.clear(),this.materialCache.clear()}_getShaderCacheForMaterial(e){let t=this.materialCache,i=t.get(e);return i===void 0&&(i=new Set,t.set(e,i)),i}_getShaderStage(e){let t=this.shaderCache,i=t.get(e);return i===void 0&&(i=new du(e),t.set(e,i)),i}},du=class{constructor(e){this.id=_y++,this.code=e,this.usedTimes=0}};function yy(n){return n===_s||n===Xo||n===qo}function My(n,e,t,i,s,r){let o=new wr,a=new uu,l=new Set,c=[],h=new Map,d=i.logarithmicDepthBuffer,u={MeshDepthMaterial:"depth",MeshDistanceMaterial:"distance",MeshNormalMaterial:"normal",MeshBasicMaterial:"basic",MeshLambertMaterial:"lambert",MeshPhongMaterial:"phong",MeshToonMaterial:"toon",MeshStandardMaterial:"physical",MeshPhysicalMaterial:"physical",MeshMatcapMaterial:"matcap",LineBasicMaterial:"basic",LineDashedMaterial:"dashed",PointsMaterial:"points",ShadowMaterial:"shadow",SpriteMaterial:"sprite"};function f(x){return l.add(x),x===0?"uv":`uv${x}`}function p(x,b,L,P,U,k){let W=P.fog,I=U.geometry,X=x.isMeshStandardMaterial||x.isMeshLambertMaterial||x.isMeshPhongMaterial?P.environment:null,J=x.isMeshStandardMaterial||x.isMeshLambertMaterial&&!x.envMap||x.isMeshPhongMaterial&&!x.envMap,q=e.get(x.envMap||X,J),re=u[x.type],Z=i.precision;x.precision!==null&&(Z=i.getMaxPrecision(x.precision),Z!==x.precision&&qe("WebGLProgram.getParameters:",x.precision,"not supported, using",Z,"instead."));let ne=I.morphAttributes.position||I.morphAttributes.normal||I.morphAttributes.color,oe=ne!==void 0?ne.length:0,Le=0;I.morphAttributes.position!==void 0&&(Le=1),I.morphAttributes.normal!==void 0&&(Le=2),I.morphAttributes.color!==void 0&&(Le=3);let Ge,Q,we,De;if(re){let Ae=Ii[re];Ge=Ae.vertexShader,Q=Ae.fragmentShader}else{Ge=x.vertexShader,Q=x.fragmentShader;let Ae=a.getVertexShaderStage(x),Mt=a.getFragmentShaderStage(x);a.update(x,Ae,Mt),we=Ae.id,De=Mt.id}let Ie=n.getRenderTarget(),ge=n.state.buffers.depth.getReversed(),We=U.isInstancedMesh===!0,Rt=U.isBatchedMesh===!0,Ve=!!x.map,at=!!x.matcap,gt=!!q,nt=gt&&q.isPMREMTexture===!0,en=!!x.aoMap,tn=!!x.lightMap,kn=!!x.bumpMap&&x.wireframe===!1,zt=!!x.normalMap,Mi=!!x.displacementMap,an=!!x.emissiveMap,ni=!!x.metalnessMap,ii=!!x.roughnessMap,si=x.anisotropy>0,z=x.clearcoat>0,ri=x.diffuseRoughness>0,Ot=x.dispersion>0,Bt=x.retroreflectivity>0,Te=x.iridescence>0,nn=x.sheen>0,Je=x.transmission>0,et=si&&!!x.anisotropyMap,C=z&&!!x.clearcoatMap,S=z&&!!x.clearcoatNormalMap,V=z&&!!x.clearcoatRoughnessMap,he=ri&&!!x.diffuseRoughnessMap,se=Te&&!!x.iridescenceMap,xe=Te&&!!x.iridescenceThicknessMap,Se=nn&&!!x.sheenColorMap,ee=nn&&!!x.sheenRoughnessMap,te=!!x.specularMap,_e=!!x.specularColorMap,N=!!x.specularIntensityMap,ie=Je&&!!x.transmissionMap,j=Je&&!!x.thicknessMap,ye=!!x.gradientMap,pe=!!x.alphaMap,ve=x.alphaTest>0,He=!!x.alphaHash,rt=!!x.extensions,ue=jn;x.toneMapped&&(Ie===null||Ie.isXRRenderTarget===!0)&&(ue=n.toneMapping);let Xe=nt?q.isCompressedCubeTexture?q.image[0].mipmaps:q.mipmaps:null,it={shaderID:re,shaderType:x.type,shaderName:x.name,vertexShader:Ge,fragmentShader:Q,defines:x.defines,customVertexShaderID:we,customFragmentShaderID:De,isRawShaderMaterial:x.isRawShaderMaterial===!0,glslVersion:x.glslVersion,precision:Z,batching:Rt,batchingColor:Rt&&U._colorsTexture!==null,instancing:We,instancingColor:We&&U.instanceColor!==null,instancingMorph:We&&U.morphTexture!==null,outputColorSpace:Ie===null?n.outputColorSpace:Ie.isXRRenderTarget===!0?Ie.texture.colorSpace:ht.workingColorSpace,alphaToCoverage:!!x.alphaToCoverage,map:Ve,matcap:at,envMap:gt,envMapMode:gt&&q.mapping,envMapPMREM:nt,envMapMaxLod:nt?Xe.length-1:null,envMapSize:nt?Xe[0].width:null,aoMap:en,lightMap:tn,bumpMap:kn,normalMap:zt,displacementMap:Mi,emissiveMap:an,normalMapObjectSpace:zt&&x.normalMapType===If,normalMapTangentSpace:zt&&x.normalMapType===uc,packedNormalMap:zt&&x.normalMapType===uc&&yy(x.normalMap.format),metalnessMap:ni,roughnessMap:ii,anisotropy:si,anisotropyMap:et,clearcoat:z,clearcoatMap:C,clearcoatNormalMap:S,clearcoatRoughnessMap:V,diffuseRoughness:ri,diffuseRoughnessMap:he,dispersion:Ot,retroreflection:Bt,iridescence:Te,iridescenceMap:se,iridescenceThicknessMap:xe,sheen:nn,sheenColorMap:Se,sheenRoughnessMap:ee,specularMap:te,specularColorMap:_e,specularIntensityMap:N,transmission:Je,transmissionMap:ie,thicknessMap:j,gradientMap:ye,opaque:x.transparent===!1&&x.blending===vs&&x.alphaToCoverage===!1,alphaMap:pe,alphaTest:ve,alphaHash:He,combine:x.combine,mapUv:Ve&&f(x.map.channel),aoMapUv:en&&f(x.aoMap.channel),lightMapUv:tn&&f(x.lightMap.channel),bumpMapUv:kn&&f(x.bumpMap.channel),normalMapUv:zt&&f(x.normalMap.channel),displacementMapUv:Mi&&f(x.displacementMap.channel),emissiveMapUv:an&&f(x.emissiveMap.channel),metalnessMapUv:ni&&f(x.metalnessMap.channel),roughnessMapUv:ii&&f(x.roughnessMap.channel),anisotropyMapUv:et&&f(x.anisotropyMap.channel),clearcoatMapUv:C&&f(x.clearcoatMap.channel),clearcoatNormalMapUv:S&&f(x.clearcoatNormalMap.channel),clearcoatRoughnessMapUv:V&&f(x.clearcoatRoughnessMap.channel),diffuseRoughnessMapUv:he&&f(x.diffuseRoughnessMap.channel),iridescenceMapUv:se&&f(x.iridescenceMap.channel),iridescenceThicknessMapUv:xe&&f(x.iridescenceThicknessMap.channel),sheenColorMapUv:Se&&f(x.sheenColorMap.channel),sheenRoughnessMapUv:ee&&f(x.sheenRoughnessMap.channel),specularMapUv:te&&f(x.specularMap.channel),specularColorMapUv:_e&&f(x.specularColorMap.channel),specularIntensityMapUv:N&&f(x.specularIntensityMap.channel),transmissionMapUv:ie&&f(x.transmissionMap.channel),thicknessMapUv:j&&f(x.thicknessMap.channel),alphaMapUv:pe&&f(x.alphaMap.channel),vertexTangents:!!I.attributes.tangent&&(zt||si),vertexNormals:!!I.attributes.normal,vertexColors:x.vertexColors,vertexAlphas:x.vertexColors===!0&&!!I.attributes.color&&I.attributes.color.itemSize===4,pointsUvs:U.isPoints===!0&&!!I.attributes.uv&&(Ve||pe),fog:!!W,useFog:x.fog===!0,fogExp2:!!W&&W.isFogExp2,flatShading:x.wireframe===!1&&(x.flatShading===!0||I.attributes.normal===void 0&&zt===!1&&(x.isMeshLambertMaterial||x.isMeshPhongMaterial||x.isMeshStandardMaterial||x.isMeshPhysicalMaterial)),sizeAttenuation:x.sizeAttenuation===!0,logarithmicDepthBuffer:d,reversedDepthBuffer:ge,skinning:U.isSkinnedMesh===!0,hasPositionAttribute:I.attributes.position!==void 0,morphTargets:I.morphAttributes.position!==void 0,morphNormals:I.morphAttributes.normal!==void 0,morphColors:I.morphAttributes.color!==void 0,morphTargetsCount:oe,morphTextureStride:Le,numSunLights:b.sun.length,numDirLights:b.directional.length,numPointLights:b.point.length,numSpotLights:b.spot.length,numSpotLightMaps:b.spotLightMap.length,numRectAreaLights:b.rectArea.length,numHemiLights:b.hemi.length,numSunLightShadows:b.sunShadowMap.length,numDirLightShadows:b.directionalShadowMap.length,numPointLightShadows:b.pointShadowMap.length,numSpotLightShadows:b.spotShadowMap.length,numSpotLightShadowsWithMaps:b.numSpotLightShadowsWithMaps,numLightProbes:b.numLightProbes,numLightProbeGrids:k.filter(Ae=>Ae.texture!==null).length,numClippingPlanes:r.numPlanes,numClipIntersection:r.numIntersection,dithering:x.dithering,shadowMapEnabled:n.shadowMap.enabled&&L.length>0,shadowMapType:n.shadowMap.type,toneMapping:ue,decodeVideoTexture:Ve&&x.map.isVideoTexture===!0&&ht.getTransfer(x.map.colorSpace)===vt,decodeVideoTextureEmissive:an&&x.emissiveMap.isVideoTexture===!0&&ht.getTransfer(x.emissiveMap.colorSpace)===vt,premultipliedAlpha:x.premultipliedAlpha,doubleSided:x.side===wn,flipSided:x.side===Wt,useDepthPacking:x.depthPacking>=0,depthPacking:x.depthPacking||0,index0AttributeName:x.index0AttributeName,extensionClipCullDistance:rt&&x.extensions.clipCullDistance===!0&&t.has("WEBGL_clip_cull_distance"),extensionMultiDraw:(rt&&x.extensions.multiDraw===!0||Rt)&&t.has("WEBGL_multi_draw"),rendererExtensionParallelShaderCompile:t.has("KHR_parallel_shader_compile"),customProgramCacheKey:x.customProgramCacheKey()};return it.vertexUv1s=l.has(1),it.vertexUv2s=l.has(2),it.vertexUv3s=l.has(3),l.clear(),it}function v(x){let b=[];if(x.shaderID?b.push(x.shaderID):(b.push(x.customVertexShaderID),b.push(x.customFragmentShaderID)),x.defines!==void 0)for(let L in x.defines)b.push(L),b.push(x.defines[L]);return x.isRawShaderMaterial===!1&&(g(b,x),m(b,x),b.push(n.outputColorSpace)),b.push(x.customProgramCacheKey),b.join()}function g(x,b){x.push(b.precision),x.push(b.outputColorSpace),x.push(b.envMapMode),x.push(b.envMapPMREM),x.push(b.envMapMaxLod),x.push(b.envMapSize),x.push(b.mapUv),x.push(b.alphaMapUv),x.push(b.lightMapUv),x.push(b.aoMapUv),x.push(b.bumpMapUv),x.push(b.normalMapUv),x.push(b.displacementMapUv),x.push(b.emissiveMapUv),x.push(b.metalnessMapUv),x.push(b.roughnessMapUv),x.push(b.anisotropyMapUv),x.push(b.clearcoatMapUv),x.push(b.clearcoatNormalMapUv),x.push(b.clearcoatRoughnessMapUv),x.push(b.diffuseRoughnessMapUv),x.push(b.iridescenceMapUv),x.push(b.iridescenceThicknessMapUv),x.push(b.sheenColorMapUv),x.push(b.sheenRoughnessMapUv),x.push(b.specularMapUv),x.push(b.specularColorMapUv),x.push(b.specularIntensityMapUv),x.push(b.transmissionMapUv),x.push(b.thicknessMapUv),x.push(b.combine),x.push(b.fogExp2),x.push(b.sizeAttenuation),x.push(b.morphTargetsCount),x.push(b.numSunLights),x.push(b.numDirLights),x.push(b.numPointLights),x.push(b.numSpotLights),x.push(b.numSpotLightMaps),x.push(b.numHemiLights),x.push(b.numRectAreaLights),x.push(b.numSunLightShadows),x.push(b.numDirLightShadows),x.push(b.numPointLightShadows),x.push(b.numSpotLightShadows),x.push(b.numSpotLightShadowsWithMaps),x.push(b.numLightProbes),x.push(b.numLightProbeGrids),x.push(b.shadowMapType),x.push(b.toneMapping),x.push(b.numClippingPlanes),x.push(b.numClipIntersection),x.push(b.depthPacking)}function m(x,b){o.disableAll(),b.instancing&&o.enable(0),b.instancingColor&&o.enable(1),b.instancingMorph&&o.enable(2),b.matcap&&o.enable(3),b.envMap&&o.enable(4),b.normalMapObjectSpace&&o.enable(5),b.normalMapTangentSpace&&o.enable(6),b.clearcoat&&o.enable(7),b.iridescence&&o.enable(8),b.alphaTest&&o.enable(9),b.vertexColors&&o.enable(10),b.vertexAlphas&&o.enable(11),b.vertexUv1s&&o.enable(12),b.vertexUv2s&&o.enable(13),b.vertexUv3s&&o.enable(14),b.vertexTangents&&o.enable(15),b.anisotropy&&o.enable(16),b.alphaHash&&o.enable(17),b.batching&&o.enable(18),b.dispersion&&o.enable(19),b.retroreflection&&o.enable(24),b.diffuseRoughness&&o.enable(25),b.batchingColor&&o.enable(20),b.gradientMap&&o.enable(21),b.packedNormalMap&&o.enable(22),b.vertexNormals&&o.enable(23),x.push(o.mask),o.disableAll(),b.fog&&o.enable(0),b.useFog&&o.enable(1),b.flatShading&&o.enable(2),b.logarithmicDepthBuffer&&o.enable(3),b.reversedDepthBuffer&&o.enable(4),b.skinning&&o.enable(5),b.morphTargets&&o.enable(6),b.morphNormals&&o.enable(7),b.morphColors&&o.enable(8),b.premultipliedAlpha&&o.enable(9),b.shadowMapEnabled&&o.enable(10),b.doubleSided&&o.enable(11),b.flipSided&&o.enable(12),b.useDepthPacking&&o.enable(13),b.dithering&&o.enable(14),b.transmission&&o.enable(15),b.sheen&&o.enable(16),b.opaque&&o.enable(17),b.pointsUvs&&o.enable(18),b.decodeVideoTexture&&o.enable(19),b.decodeVideoTextureEmissive&&o.enable(20),b.alphaToCoverage&&o.enable(21),b.numLightProbeGrids>0&&o.enable(22),b.hasPositionAttribute&&o.enable(23),x.push(o.mask)}function _(x){let b=u[x.type],L;if(b){let P=Ii[b];L=Ki.clone(P.uniforms)}else L=x.uniforms;return L}function T(x,b){let L=h.get(b);return L!==void 0?++L.usedTimes:(L=new vy(n,b,x,s),c.push(L),h.set(b,L)),L}function y(x){if(--x.usedTimes===0){let b=c.indexOf(x);c[b]=c[c.length-1],c.pop(),h.delete(x.cacheKey),x.destroy()}}function A(x){a.remove(x)}function w(){a.dispose()}return{getParameters:p,getProgramCacheKey:v,getUniforms:_,acquireProgram:T,releaseProgram:y,releaseShaderCache:A,programs:c,dispose:w}}function by(){let n=new WeakMap;function e(o){return n.has(o)}function t(o){let a=n.get(o);return a===void 0&&(a={},n.set(o,a)),a}function i(o){n.delete(o)}function s(o,a,l){n.get(o)[a]=l}function r(){n=new WeakMap}return{has:e,get:t,remove:i,update:s,dispose:r}}function Sy(n,e){return n.groupOrder!==e.groupOrder?n.groupOrder-e.groupOrder:n.renderOrder!==e.renderOrder?n.renderOrder-e.renderOrder:n.material.id!==e.material.id?n.material.id-e.material.id:n.materialVariant!==e.materialVariant?n.materialVariant-e.materialVariant:n.z!==e.z?n.z-e.z:n.id-e.id}function hp(n,e){return n.groupOrder!==e.groupOrder?n.groupOrder-e.groupOrder:n.renderOrder!==e.renderOrder?n.renderOrder-e.renderOrder:n.z!==e.z?e.z-n.z:n.id-e.id}function up(){let n=[],e=0,t=[],i=[],s=[];function r(){e=0,t.length=0,i.length=0,s.length=0}function o(u){let f=0;return u.isInstancedMesh&&(f+=2),u.isSkinnedMesh&&(f+=1),f}function a(u,f,p,v,g,m){let _=n[e];return _===void 0?(_={id:u.id,object:u,geometry:f,material:p,materialVariant:o(u),groupOrder:v,renderOrder:u.renderOrder,z:g,group:m},n[e]=_):(_.id=u.id,_.object=u,_.geometry=f,_.material=p,_.materialVariant=o(u),_.groupOrder=v,_.renderOrder=u.renderOrder,_.z=g,_.group=m),e++,_}function l(u,f,p,v,g,m,_){_.reversedDepth===!0&&(g=-g);let T=a(u,f,p,v,g,m);p.transmission>0?i.push(T):p.transparent===!0?s.push(T):t.push(T)}function c(u,f,p,v,g,m){let _=a(u,f,p,v,g,m);p.transmission>0?i.unshift(_):p.transparent===!0?s.unshift(_):t.unshift(_)}function h(u,f){t.length>1&&t.sort(u||Sy),i.length>1&&i.sort(f||hp),s.length>1&&s.sort(f||hp)}function d(){for(let u=e,f=n.length;u<f;u++){let p=n[u];if(p.id===null)break;p.id=null,p.object=null,p.geometry=null,p.material=null,p.group=null}}return{opaque:t,transmissive:i,transparent:s,init:r,push:l,unshift:c,finish:d,sort:h}}function Ey(){let n=new WeakMap;function e(i,s){let r=n.get(i),o;return r===void 0?(o=new up,n.set(i,[o])):s>=r.length?(o=new up,r.push(o)):o=r[s],o}function t(){n=new WeakMap}return{get:e,dispose:t}}function wy(){let n={};return{get:function(e){if(n[e.id]!==void 0)return n[e.id];let t;switch(e.type){case"SunLight":case"DirectionalLight":t={direction:new M,color:new Ne};break;case"SpotLight":t={position:new M,direction:new M,color:new Ne,distance:0,coneCos:0,penumbraCos:0,decay:0};break;case"PointLight":t={position:new M,color:new Ne,distance:0,decay:0};break;case"HemisphereLight":t={direction:new M,skyColor:new Ne,groundColor:new Ne};break;case"RectAreaLight":t={color:new Ne,position:new M,halfWidth:new M,halfHeight:new M};break}return n[e.id]=t,t}}}function Ty(){let n={};return{get:function(e){if(n[e.id]!==void 0)return n[e.id];let t;switch(e.type){case"SunLight":case"DirectionalLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new ce};break;case"SpotLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new ce};break;case"PointLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new ce,shadowCameraNear:1,shadowCameraFar:1e3};break}return n[e.id]=t,t}}}var Ay=0;function Ry(n,e){return(e.castShadow?2:0)-(n.castShadow?2:0)+(e.map?1:0)-(n.map?1:0)}function Cy(n){let e=new wy,t=Ty(),i={version:0,hash:{sunLength:-1,directionalLength:-1,pointLength:-1,spotLength:-1,rectAreaLength:-1,hemiLength:-1,numSunShadows:-1,numDirectionalShadows:-1,numPointShadows:-1,numSpotShadows:-1,numSpotMaps:-1,numLightProbes:-1},ambient:[0,0,0],probe:[],sun:[],sunShadow:[],sunShadowMap:[],sunShadowMatrix:[],sunShadowCascade:[],directional:[],directionalShadow:[],directionalShadowMap:[],directionalShadowMatrix:[],spot:[],spotLightMap:[],spotShadow:[],spotShadowMap:[],spotLightMatrix:[],rectArea:[],rectAreaLTC1:null,rectAreaLTC2:null,point:[],pointShadow:[],pointShadowMap:[],pointShadowMatrix:[],hemi:[],numSpotLightShadowsWithMaps:0,numLightProbes:0};for(let c=0;c<9;c++)i.probe.push(new M);let s=new M,r=new Ce,o=new Ce;function a(c){let h=0,d=0,u=0;for(let k=0;k<9;k++)i.probe[k].set(0,0,0);let f=0,p=0,v=0,g=0,m=0,_=0,T=0,y=0,A=0,w=0,x=0,b=0,L=0,P=0;c.sort(Ry);for(let k=0,W=c.length;k<W;k++){let I=c[k],X=I.color,J=I.intensity,q=I.distance,re=null;if(I.shadow&&I.shadow.map&&(I.shadow.map.texture.format===_s?re=I.shadow.map.texture:re=I.shadow.map.depthTexture||I.shadow.map.texture),I.isAmbientLight)h+=X.r*J,d+=X.g*J,u+=X.b*J;else if(I.isLightProbe){for(let Z=0;Z<9;Z++)i.probe[Z].addScaledVector(I.sh.coefficients[Z],J);P++}else if(I.isSunLight){let Z=e.get(I);if(Z.color.copy(I.color).multiplyScalar(I.intensity),I.castShadow){let ne=I.shadow,oe=t.get(I);oe.shadowIntensity=ne.intensity,oe.shadowBias=ne.bias,oe.shadowNormalBias=ne.normalBias,oe.shadowRadius=ne.radius,oe.shadowMapSize.copy(ne.mapSize).multiply(ne.getFrameExtents()),i.sunShadow[p]=oe,i.sunShadowMap[p]=re;let Le=ne.getViewportCount();for(let Ge=0;Ge<Le;Ge++)i.sunShadowMatrix[v+Ge]=ne.getMatrix(Ge),i.sunShadowCascade[v+Ge]=ne._cascadeData[Ge];v+=Le,p++}i.sun[f]=Z,f++}else if(I.isDirectionalLight){let Z=e.get(I);if(Z.color.copy(I.color).multiplyScalar(I.intensity),I.castShadow){let ne=I.shadow,oe=t.get(I);oe.shadowIntensity=ne.intensity,oe.shadowBias=ne.bias,oe.shadowNormalBias=ne.normalBias,oe.shadowRadius=ne.radius,oe.shadowMapSize=ne.mapSize,i.directionalShadow[g]=oe,i.directionalShadowMap[g]=re,i.directionalShadowMatrix[g]=I.shadow.matrix,A++}i.directional[g]=Z,g++}else if(I.isSpotLight){let Z=e.get(I);Z.position.setFromMatrixPosition(I.matrixWorld),Z.color.copy(X).multiplyScalar(J),Z.distance=q,Z.coneCos=Math.cos(I.angle),Z.penumbraCos=Math.cos(I.angle*(1-I.penumbra)),Z.decay=I.decay,i.spot[_]=Z;let ne=I.shadow;if(I.map&&(i.spotLightMap[b]=I.map,b++,ne.updateMatrices(I),I.castShadow&&L++),i.spotLightMatrix[_]=ne.matrix,I.castShadow){let oe=t.get(I);oe.shadowIntensity=ne.intensity,oe.shadowBias=ne.bias,oe.shadowNormalBias=ne.normalBias,oe.shadowRadius=ne.radius,oe.shadowMapSize=ne.mapSize,i.spotShadow[_]=oe,i.spotShadowMap[_]=re,x++}_++}else if(I.isRectAreaLight){let Z=e.get(I);Z.color.copy(X).multiplyScalar(J),Z.halfWidth.set(I.width*.5,0,0),Z.halfHeight.set(0,I.height*.5,0),i.rectArea[T]=Z,T++}else if(I.isPointLight){let Z=e.get(I);if(Z.color.copy(I.color).multiplyScalar(I.intensity),Z.distance=I.distance,Z.decay=I.decay,I.castShadow){let ne=I.shadow,oe=t.get(I);oe.shadowIntensity=ne.intensity,oe.shadowBias=ne.bias,oe.shadowNormalBias=ne.normalBias,oe.shadowRadius=ne.radius,oe.shadowMapSize=ne.mapSize,oe.shadowCameraNear=ne.camera.near,oe.shadowCameraFar=ne.camera.far,i.pointShadow[m]=oe,i.pointShadowMap[m]=re,i.pointShadowMatrix[m]=I.shadow.matrix,w++}i.point[m]=Z,m++}else if(I.isHemisphereLight){let Z=e.get(I);Z.skyColor.copy(I.color).multiplyScalar(J),Z.groundColor.copy(I.groundColor).multiplyScalar(J),i.hemi[y]=Z,y++}}T>0&&(n.has("OES_texture_float_linear")===!0?(i.rectAreaLTC1=Re.LTC_FLOAT_1,i.rectAreaLTC2=Re.LTC_FLOAT_2):(i.rectAreaLTC1=Re.LTC_HALF_1,i.rectAreaLTC2=Re.LTC_HALF_2)),i.ambient[0]=h,i.ambient[1]=d,i.ambient[2]=u;let U=i.hash;(U.sunLength!==f||U.directionalLength!==g||U.pointLength!==m||U.spotLength!==_||U.rectAreaLength!==T||U.hemiLength!==y||U.numSunShadows!==p||U.numDirectionalShadows!==A||U.numPointShadows!==w||U.numSpotShadows!==x||U.numSpotMaps!==b||U.numLightProbes!==P)&&(i.sun.length=f,i.directional.length=g,i.spot.length=_,i.rectArea.length=T,i.point.length=m,i.hemi.length=y,i.sunShadow.length=p,i.sunShadowMap.length=p,i.sunShadowMatrix.length=v,i.sunShadowCascade.length=v,i.directionalShadow.length=A,i.directionalShadowMap.length=A,i.directionalShadowMatrix.length=A,i.pointShadow.length=w,i.pointShadowMap.length=w,i.pointShadowMatrix.length=w,i.spotShadow.length=x,i.spotShadowMap.length=x,i.spotLightMatrix.length=x+b-L,i.spotLightMap.length=b,i.numSpotLightShadowsWithMaps=L,i.numLightProbes=P,U.sunLength=f,U.directionalLength=g,U.pointLength=m,U.spotLength=_,U.rectAreaLength=T,U.hemiLength=y,U.numSunShadows=p,U.numDirectionalShadows=A,U.numPointShadows=w,U.numSpotShadows=x,U.numSpotMaps=b,U.numLightProbes=P,i.version=Ay++)}function l(c,h){let d=0,u=0,f=0,p=0,v=0,g=0,m=h.matrixWorldInverse;for(let _=0,T=c.length;_<T;_++){let y=c[_];if(y.isSunLight){let A=i.sun[d];A.direction.setFromMatrixPosition(y.matrixWorld),A.direction.transformDirection(m),d++}else if(y.isDirectionalLight){let A=i.directional[u];A.direction.setFromMatrixPosition(y.matrixWorld),s.setFromMatrixPosition(y.target.matrixWorld),A.direction.sub(s),A.direction.transformDirection(m),u++}else if(y.isSpotLight){let A=i.spot[p];A.position.setFromMatrixPosition(y.matrixWorld),A.position.applyMatrix4(m),A.direction.setFromMatrixPosition(y.matrixWorld),s.setFromMatrixPosition(y.target.matrixWorld),A.direction.sub(s),A.direction.transformDirection(m),p++}else if(y.isRectAreaLight){let A=i.rectArea[v];A.position.setFromMatrixPosition(y.matrixWorld),A.position.applyMatrix4(m),o.identity(),r.copy(y.matrixWorld),r.premultiply(m),o.extractRotation(r),A.halfWidth.set(y.width*.5,0,0),A.halfHeight.set(0,y.height*.5,0),A.halfWidth.applyMatrix4(o),A.halfHeight.applyMatrix4(o),v++}else if(y.isPointLight){let A=i.point[f];A.position.setFromMatrixPosition(y.matrixWorld),A.position.applyMatrix4(m),f++}else if(y.isHemisphereLight){let A=i.hemi[g];A.direction.setFromMatrixPosition(y.matrixWorld),A.direction.transformDirection(m),g++}}}return{setup:a,setupView:l,state:i}}function dp(n){let e=new Cy(n),t=[],i=[],s=[];function r(d){h.camera=d,t.length=0,i.length=0,s.length=0}function o(d){d.isLightProbeGrid?s.push(d):t.push(d)}function a(d){i.push(d)}function l(){e.setup(t),s.sort((d,u)=>d.priority-u.priority||d.id-u.id)}function c(d){e.setupView(t,d)}let h={lightsArray:t,shadowsArray:i,lightProbeGridArray:s,camera:null,lights:e,transmissionRenderTarget:{},textureUnits:0};return{init:r,state:h,setupLights:l,setupLightsView:c,pushLight:o,pushShadow:a}}function Py(n){let e=new WeakMap;function t(s,r=0){let o=e.get(s),a;return o===void 0?(a=new dp(n),e.set(s,[a])):r>=o.length?(a=new dp(n),o.push(a)):a=o[r],a}function i(){e=new WeakMap}return{get:t,dispose:i}}var Iy=`void main() {
	gl_Position = vec4( position, 1.0 );
}`,Ly=`uniform sampler2D shadow_pass;
uniform vec2 resolution;
uniform float radius;
void main() {
	const float samples = float( VSM_SAMPLES );
	float mean = 0.0;
	float squared_mean = 0.0;
	float uvStride = samples <= 1.0 ? 0.0 : 2.0 / ( samples - 1.0 );
	float uvStart = samples <= 1.0 ? 0.0 : - 1.0;
	for ( float i = 0.0; i < samples; i ++ ) {
		float uvOffset = uvStart + i * uvStride;
		#ifdef HORIZONTAL_PASS
			vec2 distribution = texture2D( shadow_pass, ( gl_FragCoord.xy + vec2( uvOffset, 0.0 ) * radius ) / resolution ).rg;
			mean += distribution.x;
			squared_mean += distribution.y * distribution.y + distribution.x * distribution.x;
		#else
			float depth = texture2D( shadow_pass, ( gl_FragCoord.xy + vec2( 0.0, uvOffset ) * radius ) / resolution ).r;
			mean += depth;
			squared_mean += depth * depth;
		#endif
	}
	mean = mean / samples;
	squared_mean = squared_mean / samples;
	float std_dev = sqrt( max( 0.0, squared_mean - mean * mean ) );
	gl_FragColor = vec4( mean, std_dev, 0.0, 1.0 );
}`,Ny=[new M(1,0,0),new M(-1,0,0),new M(0,1,0),new M(0,-1,0),new M(0,0,1),new M(0,0,-1)],Dy=[new M(0,-1,0),new M(0,-1,0),new M(0,0,1),new M(0,0,-1),new M(0,-1,0),new M(0,-1,0)],fp=new Ce,Jo=new M,ou=new M;function Fy(n,e,t){let i=new us,s=new ce,r=new ce,o=new ct,a=new dl,l=new fl,c={},h=t.maxTextureSize,d={[xs]:Wt,[Wt]:xs,[wn]:wn},u=new It({defines:{VSM_SAMPLES:8},uniforms:{shadow_pass:{value:null},resolution:{value:new ce},radius:{value:4}},vertexShader:Iy,fragmentShader:Ly}),f=u.clone();f.defines.HORIZONTAL_PASS=1;let p=new ut;p.setAttribute("position",new Sn(new Float32Array([-1,-1,.5,3,-1,.5,-1,3,.5]),3));let v=new me(p,u),g=this;this.enabled=!1,this.autoUpdate=!0,this.needsUpdate=!1,this.type=Zs;let m=this.type;this.render=function(w,x,b){if(g.enabled===!1||g.autoUpdate===!1&&g.needsUpdate===!1||w.length===0)return;this.type===lf&&(qe("WebGLShadowMap: PCFSoftShadowMap has been removed. Using PCFShadowMap instead."),this.type=Zs);let L=n.getRenderTarget(),P=n.getActiveCubeFace(),U=n.getActiveMipmapLevel(),k=n.state;k.setBlending($i),k.buffers.depth.getReversed()===!0?k.buffers.color.setClear(0,0,0,0):k.buffers.color.setClear(1,1,1,1),k.buffers.depth.setTest(!0),k.setScissorTest(!1);let W=m!==this.type;W&&x.traverse(function(I){I.material&&(Array.isArray(I.material)?I.material.forEach(X=>X.needsUpdate=!0):I.material.needsUpdate=!0)});for(let I=0,X=w.length;I<X;I++){let J=w[I],q=J.shadow;if(q===void 0){qe("WebGLShadowMap:",J,"has no shadow.");continue}if(q.autoUpdate===!1&&q.needsUpdate===!1)continue;s.copy(q.mapSize);let re=q.getFrameExtents();s.multiply(re),r.copy(q.mapSize),(s.x>h||s.y>h)&&(s.x>h&&(r.x=Math.floor(h/re.x),s.x=r.x*re.x,q.mapSize.x=r.x),s.y>h&&(r.y=Math.floor(h/re.y),s.y=r.y*re.y,q.mapSize.y=r.y));let Z=n.state.buffers.depth.getReversed();if(q.camera._reversedDepth=Z,q.map===null||W===!0){if(q.map!==null&&(q.map.depthTexture!==null&&(q.map.depthTexture.dispose(),q.map.depthTexture=null),q.map.dispose()),this.type===Lr){if(J.isPointLight){qe("WebGLShadowMap: VSM shadow maps are not supported for PointLights. Use PCF or BasicShadowMap instead.");continue}q.map=new sn(s.x,s.y,{format:_s,type:Qt,minFilter:Xt,magFilter:Xt,generateMipmaps:!1}),q.map.texture.name=J.name+".shadowMap",q.map.depthTexture=new Wi(s.x,s.y,Hn),q.map.depthTexture.name=J.name+".shadowMapDepth",q.map.depthTexture.format=Vi,q.map.depthTexture.compareFunction=null,q.map.depthTexture.minFilter=jt,q.map.depthTexture.magFilter=jt}else J.isPointLight?(q.map=new ys(s.x),q.map.depthTexture=new Eo(s.x,xi)):(q.map=new sn(s.x,s.y),q.map.depthTexture=new Wi(s.x,s.y,xi)),q.map.depthTexture.name=J.name+".shadowMap",q.map.depthTexture.format=Vi,this.type===Zs?(q.map.depthTexture.compareFunction=Z?Jh:Yh,q.map.depthTexture.minFilter=Xt,q.map.depthTexture.magFilter=Xt):(q.map.depthTexture.compareFunction=null,q.map.depthTexture.minFilter=jt,q.map.depthTexture.magFilter=jt);q.camera.updateProjectionMatrix()}q.map.isWebGLCubeRenderTarget!==!0&&(q.map.width!==s.x||q.map.height!==s.y)&&q.map.setSize(s.x,s.y);let ne=q.map.isWebGLCubeRenderTarget?6:q.getViewportCount();J.isPointLight!==!0&&q.updateMatrices(J,b);let oe=(q.camera.layers.mask&4294967294)!==0?q.camera.layers:b.layers;for(let Le=0;Le<ne;Le++){let Ge=q.getCamera(Le);if(J.isPointLight){let Q=q.camera,we=q.matrix,De=J.distance||Q.far;De!==Q.far&&(Q.far=De,Q.updateProjectionMatrix()),Jo.setFromMatrixPosition(J.matrixWorld),Q.position.copy(Jo),ou.copy(Q.position),ou.add(Ny[Le]),Q.up.copy(Dy[Le]),Q.lookAt(ou),Q.updateMatrixWorld(),we.makeTranslation(-Jo.x,-Jo.y,-Jo.z),fp.multiplyMatrices(Q.projectionMatrix,Q.matrixWorldInverse),q._frustum.setFromProjectionMatrix(fp,Q.coordinateSystem,Q.reversedDepth)}if(q.map.isWebGLCubeRenderTarget)n.setRenderTarget(q.map,Le),n.clear();else{Le===0&&(n.setRenderTarget(q.map),n.clear());let Q=q.getViewport(Le);o.set(r.x*Q.x,r.y*Q.y,r.x*Q.z,r.y*Q.w),k.viewport(o)}i=q.getFrustum(Le),y(x,b,Ge,J,oe,this.type)}q.isPointLightShadow!==!0&&this.type===Lr&&_(q,b),q.needsUpdate=!1}m=this.type,g.needsUpdate=!1,n.setRenderTarget(L,P,U)};function _(w,x){let b=e.update(v);u.defines.VSM_SAMPLES!==w.blurSamples&&(u.defines.VSM_SAMPLES=w.blurSamples,f.defines.VSM_SAMPLES=w.blurSamples,u.needsUpdate=!0,f.needsUpdate=!0),w.mapPass===null?w.mapPass=new sn(s.x,s.y,{format:_s,type:Qt}):(w.mapPass.width!==w.map.width||w.mapPass.height!==w.map.height)&&w.mapPass.setSize(w.map.width,w.map.height),u.uniforms.shadow_pass.value=w.map.depthTexture,u.uniforms.resolution.value.set(w.map.width,w.map.height),u.uniforms.radius.value=w.radius,n.setRenderTarget(w.mapPass),n.clear(),n.renderBufferDirect(x,null,b,u,v,null),f.uniforms.shadow_pass.value=w.mapPass.texture,f.uniforms.resolution.value.set(w.map.width,w.map.height),f.uniforms.radius.value=w.radius,n.setRenderTarget(w.map),n.clear(),n.renderBufferDirect(x,null,b,f,v,null)}function T(w,x,b,L){let P=null,U=b.isPointLight===!0?w.customDistanceMaterial:w.customDepthMaterial;if(U!==void 0)P=U;else if(P=b.isPointLight===!0?l:a,n.localClippingEnabled&&x.clipShadows===!0&&Array.isArray(x.clippingPlanes)&&x.clippingPlanes.length!==0||x.displacementMap&&x.displacementScale!==0||x.alphaMap&&x.alphaTest>0||x.map&&x.alphaTest>0||x.alphaToCoverage===!0){let k=P.uuid,W=x.uuid,I=c[k];I===void 0&&(I={},c[k]=I);let X=I[W];X===void 0&&(X=P.clone(),I[W]=X,x.addEventListener("dispose",A)),P=X}if(P.visible=x.visible,P.wireframe=x.wireframe,L===Lr?P.side=x.shadowSide!==null?x.shadowSide:x.side:P.side=x.shadowSide!==null?x.shadowSide:d[x.side],P.alphaMap=x.alphaMap,P.alphaTest=x.alphaToCoverage===!0?.5:x.alphaTest,P.map=x.map,P.clipShadows=x.clipShadows,P.clippingPlanes=x.clippingPlanes,P.clipIntersection=x.clipIntersection,P.displacementMap=x.displacementMap,P.displacementScale=x.displacementScale,P.displacementBias=x.displacementBias,P.wireframeLinewidth=x.wireframeLinewidth,P.linewidth=x.linewidth,b.isPointLight===!0&&P.isMeshDistanceMaterial===!0){let k=n.properties.get(P);k.light=b}return P}function y(w,x,b,L,P,U){if(w.visible===!1)return;if(w.layers.test(P)&&(w.isMesh||w.isLine||w.isPoints)&&(w.castShadow||w.receiveShadow&&U===Lr)&&(!w.frustumCulled||w.intersectsFrustum(i))){w.modelViewMatrix.multiplyMatrices(b.matrixWorldInverse,w.matrixWorld);let I=e.update(w),X=w.material;if(Array.isArray(X)){let J=I.groups;for(let q=0,re=J.length;q<re;q++){let Z=J[q],ne=X[Z.materialIndex];if(ne&&ne.visible){let oe=T(w,ne,L,U);w.onBeforeShadow(n,w,x,b,I,oe,Z),n.renderBufferDirect(b,null,I,oe,w,Z),w.onAfterShadow(n,w,x,b,I,oe,Z)}}}else if(X.visible){let J=T(w,X,L,U);w.onBeforeShadow(n,w,x,b,I,J,null),n.renderBufferDirect(b,null,I,J,w,null),w.onAfterShadow(n,w,x,b,I,J,null)}}let W=w.children;for(let I=0,X=W.length;I<X;I++)y(W[I],x,b,L,P,U)}function A(w){w.target.removeEventListener("dispose",A);for(let b in c){let L=c[b],P=w.target.uuid;P in L&&(L[P].dispose(),delete L[P])}}}function Uy(n,e){function t(){let N=!1,ie=new ct,j=null,ye=new ct(0,0,0,0);return{setMask:function(pe){j!==pe&&!N&&(n.colorMask(pe,pe,pe,pe),j=pe)},setLocked:function(pe){N=pe},setClear:function(pe,ve,He,rt,ue){ue===!0&&(pe*=rt,ve*=rt,He*=rt),ie.set(pe,ve,He,rt),ye.equals(ie)===!1&&(n.clearColor(pe,ve,He,rt),ye.copy(ie))},reset:function(){N=!1,j=null,ye.set(-1,0,0,0)}}}function i(){let N=!1,ie=!1,j=null,ye=null,pe=null;return{setReversed:function(ve){if(ie!==ve){let He=e.get("EXT_clip_control");ve?He.clipControlEXT(He.LOWER_LEFT_EXT,He.ZERO_TO_ONE_EXT):He.clipControlEXT(He.LOWER_LEFT_EXT,He.NEGATIVE_ONE_TO_ONE_EXT),ie=ve;let rt=pe;pe=null,this.setClear(rt)}},getReversed:function(){return ie},setTest:function(ve){ve?ge(n.DEPTH_TEST):We(n.DEPTH_TEST)},setMask:function(ve){j!==ve&&!N&&(n.depthMask(ve),j=ve)},setFunc:function(ve){if(ie&&(ve=Vf[ve]),ye!==ve){switch(ve){case Ga:n.depthFunc(n.NEVER);break;case Wa:n.depthFunc(n.ALWAYS);break;case Xa:n.depthFunc(n.LESS);break;case Mr:n.depthFunc(n.LEQUAL);break;case qa:n.depthFunc(n.EQUAL);break;case Ya:n.depthFunc(n.GEQUAL);break;case Ja:n.depthFunc(n.GREATER);break;case $a:n.depthFunc(n.NOTEQUAL);break;default:n.depthFunc(n.LEQUAL)}ye=ve}},setLocked:function(ve){N=ve},setClear:function(ve){pe!==ve&&(pe=ve,ie&&(ve=1-ve),n.clearDepth(ve))},reset:function(){N=!1,j=null,ye=null,pe=null,ie=!1}}}function s(){let N=!1,ie=null,j=null,ye=null,pe=null,ve=null,He=null,rt=null,ue=null;return{setTest:function(Xe){N||(Xe?ge(n.STENCIL_TEST):We(n.STENCIL_TEST))},setMask:function(Xe){ie!==Xe&&!N&&(n.stencilMask(Xe),ie=Xe)},setFunc:function(Xe,it,Ae){(j!==Xe||ye!==it||pe!==Ae)&&(n.stencilFunc(Xe,it,Ae),j=Xe,ye=it,pe=Ae)},setOp:function(Xe,it,Ae){(ve!==Xe||He!==it||rt!==Ae)&&(n.stencilOp(Xe,it,Ae),ve=Xe,He=it,rt=Ae)},setLocked:function(Xe){N=Xe},setClear:function(Xe){ue!==Xe&&(n.clearStencil(Xe),ue=Xe)},reset:function(){N=!1,ie=null,j=null,ye=null,pe=null,ve=null,He=null,rt=null,ue=null}}}let r=new t,o=new i,a=new s,l={},c=new WeakMap,h={},d={},u={},f=new WeakMap,p=[],v=null,g=!1,m=null,_=null,T=null,y=null,A=null,w=null,x=null,b=new Ne(0,0,0),L=0,P=!1,U=null,k=null,W=null,I=null,X=null,J=n.getParameter(n.MAX_COMBINED_TEXTURE_IMAGE_UNITS),q=!1,re=0,Z=n.getParameter(n.VERSION);Z.indexOf("WebGL")!==-1?(re=parseFloat(/^WebGL (\d)/.exec(Z)[1]),q=re>=1):Z.indexOf("OpenGL ES")!==-1&&(re=parseFloat(/^OpenGL ES (\d)/.exec(Z)[1]),q=re>=2);let ne=null,oe={},Le=n.getParameter(n.SCISSOR_BOX),Ge=n.getParameter(n.VIEWPORT),Q=new ct().fromArray(Le),we=new ct().fromArray(Ge);function De(N,ie,j,ye){let pe=new Uint8Array(4),ve=n.createTexture();n.bindTexture(N,ve),n.texParameteri(N,n.TEXTURE_MIN_FILTER,n.NEAREST),n.texParameteri(N,n.TEXTURE_MAG_FILTER,n.NEAREST);for(let He=0;He<j;He++)N===n.TEXTURE_3D||N===n.TEXTURE_2D_ARRAY?n.texImage3D(ie,0,n.RGBA,1,1,ye,0,n.RGBA,n.UNSIGNED_BYTE,pe):n.texImage2D(ie+He,0,n.RGBA,1,1,0,n.RGBA,n.UNSIGNED_BYTE,pe);return ve}let Ie={};Ie[n.TEXTURE_2D]=De(n.TEXTURE_2D,n.TEXTURE_2D,1),Ie[n.TEXTURE_CUBE_MAP]=De(n.TEXTURE_CUBE_MAP,n.TEXTURE_CUBE_MAP_POSITIVE_X,6),Ie[n.TEXTURE_2D_ARRAY]=De(n.TEXTURE_2D_ARRAY,n.TEXTURE_2D_ARRAY,1,1),Ie[n.TEXTURE_3D]=De(n.TEXTURE_3D,n.TEXTURE_3D,1,1),r.setClear(0,0,0,1),o.setClear(1),a.setClear(0),ge(n.DEPTH_TEST),o.setFunc(Mr),kn(!1),zt(Dh),ge(n.CULL_FACE),en($i);function ge(N){h[N]!==!0&&(n.enable(N),h[N]=!0)}function We(N){h[N]!==!1&&(n.disable(N),h[N]=!1)}function Rt(N,ie){return u[N]!==ie?(n.bindFramebuffer(N,ie),u[N]=ie,N===n.DRAW_FRAMEBUFFER&&(u[n.FRAMEBUFFER]=ie),N===n.FRAMEBUFFER&&(u[n.DRAW_FRAMEBUFFER]=ie),!0):!1}function Ve(N,ie){let j=p,ye=!1;if(N){j=f.get(ie),j===void 0&&(j=[],f.set(ie,j));let pe=N.textures;if(j.length!==pe.length||j[0]!==n.COLOR_ATTACHMENT0){for(let ve=0,He=pe.length;ve<He;ve++)j[ve]=n.COLOR_ATTACHMENT0+ve;j.length=pe.length,ye=!0}}else j[0]!==n.BACK&&(j[0]=n.BACK,ye=!0);ye&&n.drawBuffers(j)}function at(N){return v!==N?(n.useProgram(N),v=N,!0):!1}let gt={[js]:n.FUNC_ADD,[hf]:n.FUNC_SUBTRACT,[uf]:n.FUNC_REVERSE_SUBTRACT};gt[df]=n.MIN,gt[ff]=n.MAX;let nt={[pf]:n.ZERO,[mf]:n.ONE,[gf]:n.SRC_COLOR,[Oh]:n.SRC_ALPHA,[bf]:n.SRC_ALPHA_SATURATE,[yf]:n.DST_COLOR,[vf]:n.DST_ALPHA,[xf]:n.ONE_MINUS_SRC_COLOR,[Bh]:n.ONE_MINUS_SRC_ALPHA,[Mf]:n.ONE_MINUS_DST_COLOR,[_f]:n.ONE_MINUS_DST_ALPHA,[Sf]:n.CONSTANT_COLOR,[Ef]:n.ONE_MINUS_CONSTANT_COLOR,[wf]:n.CONSTANT_ALPHA,[Tf]:n.ONE_MINUS_CONSTANT_ALPHA};function en(N,ie,j,ye,pe,ve,He,rt,ue,Xe){if(N===$i){g===!0&&(We(n.BLEND),g=!1);return}if(g===!1&&(ge(n.BLEND),g=!0),N!==cf){if(N!==m||Xe!==P){if((_!==js||A!==js)&&(n.blendEquation(n.FUNC_ADD),_=js,A=js),Xe)switch(N){case vs:n.blendFuncSeparate(n.ONE,n.ONE_MINUS_SRC_ALPHA,n.ONE,n.ONE_MINUS_SRC_ALPHA);break;case Ci:n.blendFunc(n.ONE,n.ONE);break;case Fh:n.blendFuncSeparate(n.ZERO,n.ONE_MINUS_SRC_COLOR,n.ZERO,n.ONE);break;case Uh:n.blendFuncSeparate(n.DST_COLOR,n.ONE_MINUS_SRC_ALPHA,n.ZERO,n.ONE);break;default:je("WebGLState: Invalid blending: ",N);break}else switch(N){case vs:n.blendFuncSeparate(n.SRC_ALPHA,n.ONE_MINUS_SRC_ALPHA,n.ONE,n.ONE_MINUS_SRC_ALPHA);break;case Ci:n.blendFuncSeparate(n.SRC_ALPHA,n.ONE,n.ONE,n.ONE);break;case Fh:je("WebGLState: SubtractiveBlending requires material.premultipliedAlpha = true");break;case Uh:je("WebGLState: MultiplyBlending requires material.premultipliedAlpha = true");break;default:je("WebGLState: Invalid blending: ",N);break}T=null,y=null,w=null,x=null,b.set(0,0,0),L=0,m=N,P=Xe}return}pe=pe||ie,ve=ve||j,He=He||ye,(ie!==_||pe!==A)&&(n.blendEquationSeparate(gt[ie],gt[pe]),_=ie,A=pe),(j!==T||ye!==y||ve!==w||He!==x)&&(n.blendFuncSeparate(nt[j],nt[ye],nt[ve],nt[He]),T=j,y=ye,w=ve,x=He),(rt.equals(b)===!1||ue!==L)&&(n.blendColor(rt.r,rt.g,rt.b,ue),b.copy(rt),L=ue),m=N,P=!1}function tn(N,ie){N.side===wn?We(n.CULL_FACE):ge(n.CULL_FACE);let j=N.side===Wt;ie&&(j=!j),kn(j),N.blending===vs&&N.transparent===!1?en($i):en(N.blending,N.blendEquation,N.blendSrc,N.blendDst,N.blendEquationAlpha,N.blendSrcAlpha,N.blendDstAlpha,N.blendColor,N.blendAlpha,N.premultipliedAlpha),o.setFunc(N.depthFunc),o.setTest(N.depthTest),o.setMask(N.depthWrite),r.setMask(N.colorWrite);let ye=N.stencilWrite;a.setTest(ye),ye&&(a.setMask(N.stencilWriteMask),a.setFunc(N.stencilFunc,N.stencilRef,N.stencilFuncMask),a.setOp(N.stencilFail,N.stencilZFail,N.stencilZPass)),an(N.polygonOffset,N.polygonOffsetFactor,N.polygonOffsetUnits),N.alphaToCoverage===!0?ge(n.SAMPLE_ALPHA_TO_COVERAGE):We(n.SAMPLE_ALPHA_TO_COVERAGE)}function kn(N){U!==N&&(N?n.frontFace(n.CW):n.frontFace(n.CCW),U=N)}function zt(N){N!==of?(ge(n.CULL_FACE),N!==k&&(N===Dh?n.cullFace(n.BACK):N===af?n.cullFace(n.FRONT):n.cullFace(n.FRONT_AND_BACK))):We(n.CULL_FACE),k=N}function Mi(N){N!==W&&(q&&n.lineWidth(N),W=N)}function an(N,ie,j){N?(ge(n.POLYGON_OFFSET_FILL),(I!==ie||X!==j)&&(I=ie,X=j,o.getReversed()&&(ie=-ie,j=-j),n.polygonOffset(ie,j))):We(n.POLYGON_OFFSET_FILL)}function ni(N){N?ge(n.SCISSOR_TEST):We(n.SCISSOR_TEST)}function ii(N){N===void 0&&(N=n.TEXTURE0+J-1),ne!==N&&(n.activeTexture(N),ne=N)}function si(N,ie,j){j===void 0&&(ne===null?j=n.TEXTURE0+J-1:j=ne);let ye=oe[j];ye===void 0&&(ye={type:void 0,texture:void 0},oe[j]=ye),(ye.type!==N||ye.texture!==ie)&&(ne!==j&&(n.activeTexture(j),ne=j),n.bindTexture(N,ie||Ie[N]),ye.type=N,ye.texture=ie)}function z(){let N=oe[ne];N!==void 0&&N.type!==void 0&&(n.bindTexture(N.type,null),N.type=void 0,N.texture=void 0)}function ri(){try{n.compressedTexImage2D(...arguments)}catch(N){je("WebGLState:",N)}}function Ot(){try{n.compressedTexImage3D(...arguments)}catch(N){je("WebGLState:",N)}}function Bt(){try{n.texSubImage2D(...arguments)}catch(N){je("WebGLState:",N)}}function Te(){try{n.texSubImage3D(...arguments)}catch(N){je("WebGLState:",N)}}function nn(){try{n.compressedTexSubImage2D(...arguments)}catch(N){je("WebGLState:",N)}}function Je(){try{n.compressedTexSubImage3D(...arguments)}catch(N){je("WebGLState:",N)}}function et(){try{n.texStorage2D(...arguments)}catch(N){je("WebGLState:",N)}}function C(){try{n.texStorage3D(...arguments)}catch(N){je("WebGLState:",N)}}function S(){try{n.texImage2D(...arguments)}catch(N){je("WebGLState:",N)}}function V(){try{n.texImage3D(...arguments)}catch(N){je("WebGLState:",N)}}function he(N){return d[N]!==void 0?d[N]:n.getParameter(N)}function se(N,ie){d[N]!==ie&&(n.pixelStorei(N,ie),d[N]=ie)}function xe(N){Q.equals(N)===!1&&(n.scissor(N.x,N.y,N.z,N.w),Q.copy(N))}function Se(N){we.equals(N)===!1&&(n.viewport(N.x,N.y,N.z,N.w),we.copy(N))}function ee(N,ie){let j=c.get(ie);j===void 0&&(j=new WeakMap,c.set(ie,j));let ye=j.get(N);ye===void 0&&(ye=n.getUniformBlockIndex(ie,N.name),n.uniformBlockBinding(ie,ye,ye),j.set(N,ye))}function te(N,ie,j){let pe=c.get(ie).get(N);l[pe]!==j&&(n.bindBufferBase(n.UNIFORM_BUFFER,pe,j),l[pe]=j)}function _e(){n.disable(n.BLEND),n.disable(n.CULL_FACE),n.disable(n.DEPTH_TEST),n.disable(n.POLYGON_OFFSET_FILL),n.disable(n.SCISSOR_TEST),n.disable(n.STENCIL_TEST),n.disable(n.SAMPLE_ALPHA_TO_COVERAGE),n.blendEquation(n.FUNC_ADD),n.blendFunc(n.ONE,n.ZERO),n.blendFuncSeparate(n.ONE,n.ZERO,n.ONE,n.ZERO),n.blendColor(0,0,0,0),n.colorMask(!0,!0,!0,!0),n.clearColor(0,0,0,0),n.depthMask(!0),n.depthFunc(n.LESS),o.setReversed(!1),n.clearDepth(1),n.stencilMask(4294967295),n.stencilFunc(n.ALWAYS,0,4294967295),n.stencilOp(n.KEEP,n.KEEP,n.KEEP),n.clearStencil(0),n.cullFace(n.BACK),n.frontFace(n.CCW),n.polygonOffset(0,0),n.activeTexture(n.TEXTURE0),n.bindFramebuffer(n.FRAMEBUFFER,null),n.bindFramebuffer(n.DRAW_FRAMEBUFFER,null),n.bindFramebuffer(n.READ_FRAMEBUFFER,null),n.useProgram(null),n.lineWidth(1),n.scissor(0,0,n.canvas.width,n.canvas.height),n.viewport(0,0,n.canvas.width,n.canvas.height),n.pixelStorei(n.PACK_ALIGNMENT,4),n.pixelStorei(n.UNPACK_ALIGNMENT,4),n.pixelStorei(n.UNPACK_FLIP_Y_WEBGL,!1),n.pixelStorei(n.UNPACK_PREMULTIPLY_ALPHA_WEBGL,!1),n.pixelStorei(n.UNPACK_COLORSPACE_CONVERSION_WEBGL,n.BROWSER_DEFAULT_WEBGL),n.pixelStorei(n.PACK_ROW_LENGTH,0),n.pixelStorei(n.PACK_SKIP_PIXELS,0),n.pixelStorei(n.PACK_SKIP_ROWS,0),n.pixelStorei(n.UNPACK_ROW_LENGTH,0),n.pixelStorei(n.UNPACK_IMAGE_HEIGHT,0),n.pixelStorei(n.UNPACK_SKIP_PIXELS,0),n.pixelStorei(n.UNPACK_SKIP_ROWS,0),n.pixelStorei(n.UNPACK_SKIP_IMAGES,0),h={},d={},ne=null,oe={},u={},l={},f=new WeakMap,p=[],v=null,g=!1,m=null,_=null,T=null,y=null,A=null,w=null,x=null,b=new Ne(0,0,0),L=0,P=!1,U=null,k=null,W=null,I=null,X=null,Q.set(0,0,n.canvas.width,n.canvas.height),we.set(0,0,n.canvas.width,n.canvas.height),r.reset(),o.reset(),a.reset()}return{buffers:{color:r,depth:o,stencil:a},enable:ge,disable:We,bindFramebuffer:Rt,drawBuffers:Ve,useProgram:at,setBlending:en,setMaterial:tn,setFlipSided:kn,setCullFace:zt,setLineWidth:Mi,setPolygonOffset:an,setScissorTest:ni,activeTexture:ii,bindTexture:si,unbindTexture:z,compressedTexImage2D:ri,compressedTexImage3D:Ot,texImage2D:S,texImage3D:V,pixelStorei:se,getParameter:he,updateUBOMapping:ee,uniformBlockBinding:te,texStorage2D:et,texStorage3D:C,texSubImage2D:Bt,texSubImage3D:Te,compressedTexSubImage2D:nn,compressedTexSubImage3D:Je,scissor:xe,viewport:Se,reset:_e}}function Oy(n,e,t,i,s,r,o){let a=e.has("WEBGL_multisampled_render_to_texture")?e.get("WEBGL_multisampled_render_to_texture"):null,l=typeof navigator>"u"?!1:/OculusBrowser/g.test(navigator.userAgent),c=new ce,h=new WeakMap,d=new Set,u,f=new WeakMap,p=new Set,v=new FinalizationRegistry(C=>p.delete(C)),g=!1;try{g=typeof OffscreenCanvas<"u"&&new OffscreenCanvas(1,1).getContext("2d")!==null}catch{}function m(C,S){return g?new OffscreenCanvas(C,S):mo("canvas")}function _(C,S,V){let he=1,se=et(C);if((se.width>V||se.height>V)&&(he=V/Math.max(se.width,se.height)),he<1)if(typeof HTMLImageElement<"u"&&C instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&C instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&C instanceof ImageBitmap||typeof VideoFrame<"u"&&C instanceof VideoFrame){let xe=Math.floor(he*se.width),Se=Math.floor(he*se.height);u===void 0&&(u=m(xe,Se));let ee=S?m(xe,Se):u;return ee.width=xe,ee.height=Se,ee.getContext("2d").drawImage(C,0,0,xe,Se),qe("WebGLRenderer: Texture has been resized from ("+se.width+"x"+se.height+") to ("+xe+"x"+Se+")."),ee}else return"data"in C&&qe("WebGLRenderer: Image in DataTexture is too big ("+se.width+"x"+se.height+")."),C;return C}function T(C){return C.generateMipmaps}function y(C){n.generateMipmap(C)}function A(C){return C.isWebGLCubeRenderTarget?n.TEXTURE_CUBE_MAP:C.isWebGL3DRenderTarget?n.TEXTURE_3D:C.isWebGLArrayRenderTarget||C.isCompressedArrayTexture?n.TEXTURE_2D_ARRAY:n.TEXTURE_2D}function w(C,S,V,he,se,xe=!1){if(C!==null){if(n[C]!==void 0)return n[C];qe("WebGLRenderer: Attempt to use non-existing WebGL internal format '"+C+"'")}let Se;he&&(Se=e.get("EXT_texture_norm16"),Se||qe("WebGLRenderer: Unable to use normalized textures without EXT_texture_norm16 extension"));let ee=S;if(S===n.RED&&(V===n.FLOAT&&(ee=n.R32F),V===n.HALF_FLOAT&&(ee=n.R16F),V===n.UNSIGNED_BYTE&&(ee=n.R8),V===n.UNSIGNED_SHORT&&Se&&(ee=Se.R16_EXT),V===n.SHORT&&Se&&(ee=Se.R16_SNORM_EXT)),S===n.RED_INTEGER&&(V===n.UNSIGNED_BYTE&&(ee=n.R8UI),V===n.UNSIGNED_SHORT&&(ee=n.R16UI),V===n.UNSIGNED_INT&&(ee=n.R32UI),V===n.BYTE&&(ee=n.R8I),V===n.SHORT&&(ee=n.R16I),V===n.INT&&(ee=n.R32I)),S===n.RG&&(V===n.FLOAT&&(ee=n.RG32F),V===n.HALF_FLOAT&&(ee=n.RG16F),V===n.UNSIGNED_BYTE&&(ee=n.RG8),V===n.UNSIGNED_SHORT&&Se&&(ee=Se.RG16_EXT),V===n.SHORT&&Se&&(ee=Se.RG16_SNORM_EXT)),S===n.RG_INTEGER&&(V===n.UNSIGNED_BYTE&&(ee=n.RG8UI),V===n.UNSIGNED_SHORT&&(ee=n.RG16UI),V===n.UNSIGNED_INT&&(ee=n.RG32UI),V===n.BYTE&&(ee=n.RG8I),V===n.SHORT&&(ee=n.RG16I),V===n.INT&&(ee=n.RG32I)),S===n.RGB_INTEGER&&(V===n.UNSIGNED_BYTE&&(ee=n.RGB8UI),V===n.UNSIGNED_SHORT&&(ee=n.RGB16UI),V===n.UNSIGNED_INT&&(ee=n.RGB32UI),V===n.BYTE&&(ee=n.RGB8I),V===n.SHORT&&(ee=n.RGB16I),V===n.INT&&(ee=n.RGB32I)),S===n.RGBA_INTEGER&&(V===n.UNSIGNED_BYTE&&(ee=n.RGBA8UI),V===n.UNSIGNED_SHORT&&(ee=n.RGBA16UI),V===n.UNSIGNED_INT&&(ee=n.RGBA32UI),V===n.BYTE&&(ee=n.RGBA8I),V===n.SHORT&&(ee=n.RGBA16I),V===n.INT&&(ee=n.RGBA32I)),S===n.RGB&&(V===n.UNSIGNED_SHORT&&Se&&(ee=Se.RGB16_EXT),V===n.SHORT&&Se&&(ee=Se.RGB16_SNORM_EXT),V===n.UNSIGNED_INT_5_9_9_9_REV&&(ee=n.RGB9_E5),V===n.UNSIGNED_INT_10F_11F_11F_REV&&(ee=n.R11F_G11F_B10F)),S===n.RGBA){let te=xe?po:ht.getTransfer(se);V===n.FLOAT&&(ee=n.RGBA32F),V===n.HALF_FLOAT&&(ee=n.RGBA16F),V===n.UNSIGNED_BYTE&&(ee=te===vt?n.SRGB8_ALPHA8:n.RGBA8),V===n.UNSIGNED_SHORT&&Se&&(ee=Se.RGBA16_EXT),V===n.SHORT&&Se&&(ee=Se.RGBA16_SNORM_EXT),V===n.UNSIGNED_SHORT_4_4_4_4&&(ee=n.RGBA4),V===n.UNSIGNED_SHORT_5_5_5_1&&(ee=n.RGB5_A1)}return(ee===n.R16F||ee===n.R32F||ee===n.RG16F||ee===n.RG32F||ee===n.RGBA16F||ee===n.RGBA32F)&&e.get("EXT_color_buffer_float"),ee}function x(C,S){let V;return C?S===null||S===xi||S===er?V=n.DEPTH24_STENCIL8:S===Hn?V=n.DEPTH32F_STENCIL8:S===Dr&&(V=n.DEPTH24_STENCIL8,qe("DepthTexture: 16 bit depth attachment is not supported with stencil. Using 24-bit attachment.")):S===null||S===xi||S===er?V=n.DEPTH_COMPONENT24:S===Hn?V=n.DEPTH_COMPONENT32F:S===Dr&&(V=n.DEPTH_COMPONENT16),V}function b(C,S){return T(C)===!0||C.isFramebufferTexture&&C.minFilter!==jt&&C.minFilter!==Xt?Math.log2(Math.max(S.width,S.height))+1:C.mipmaps.length>0?C.mipmaps.length:C.isCompressedTexture&&Array.isArray(C.image)?S.mipmaps.length:1}function L(C){let S=new WeakRef(C);i.get(C).__ref=S,p.add(S),v.register(C,S,S)}function P(C){let S=i.get(C).__ref;S!==void 0&&(p.delete(S),v.unregister(S))}function U(C){W(C.target)}function k(C){I(C.target)}function W(C){C.removeEventListener("dispose",U),P(C),J(C),C.isVideoTexture&&h.delete(C),C.isHTMLTexture&&d.delete(C)}function I(C){C.removeEventListener("dispose",k),P(C),re(C)}function X(){for(let C of p){let S=C.deref();S!==void 0&&(S.isRenderTarget===!0?I(S):W(S))}p.clear(),d.clear()}function J(C){let S=i.get(C);if(S.__webglInit===void 0)return;let V=C.source,he=f.get(V);if(he){let se=he[S.__cacheKey];se.usedTimes--,se.usedTimes===0&&q(C),Object.keys(he).length===0&&f.delete(V)}i.remove(C)}function q(C){let S=i.get(C);n.deleteTexture(S.__webglTexture);let V=C.source,he=f.get(V);delete he[S.__cacheKey],o.memory.textures--}function re(C){let S=i.get(C);S.__depthDisposeCallback&&S.__depthDisposeCallback();let V=C.depthTexture;if(V&&V.renderTarget===C&&W(V),C.isWebGLCubeRenderTarget)for(let se=0;se<6;se++){if(Array.isArray(S.__webglFramebuffer[se]))for(let xe=0;xe<S.__webglFramebuffer[se].length;xe++)n.deleteFramebuffer(S.__webglFramebuffer[se][xe]);else n.deleteFramebuffer(S.__webglFramebuffer[se]);S.__webglDepthbuffer&&n.deleteRenderbuffer(S.__webglDepthbuffer[se])}else{if(Array.isArray(S.__webglFramebuffer))for(let se=0;se<S.__webglFramebuffer.length;se++)n.deleteFramebuffer(S.__webglFramebuffer[se]);else n.deleteFramebuffer(S.__webglFramebuffer);if(S.__webglDepthbuffer&&n.deleteRenderbuffer(S.__webglDepthbuffer),S.__webglMultisampledFramebuffer&&n.deleteFramebuffer(S.__webglMultisampledFramebuffer),S.__webglColorRenderbuffer)for(let se=0;se<S.__webglColorRenderbuffer.length;se++)S.__webglColorRenderbuffer[se]&&n.deleteRenderbuffer(S.__webglColorRenderbuffer[se]);S.__webglDepthRenderbuffer&&n.deleteRenderbuffer(S.__webglDepthRenderbuffer)}let he=C.textures;for(let se=0,xe=he.length;se<xe;se++){let Se=i.get(he[se]);Se.__webglTexture&&(n.deleteTexture(Se.__webglTexture),o.memory.textures--),i.remove(he[se])}i.remove(C)}let Z=0;function ne(){Z=0}function oe(){return Z}function Le(C){Z=C}function Ge(){let C=Z;return C>=s.maxTextures&&qe("WebGLTextures: Trying to use "+(C+1)+" texture units while this GPU supports only "+s.maxTextures),Z+=1,C}function Q(C){let S=[];return S.push(C.wrapS),S.push(C.wrapT),S.push(C.wrapR||0),S.push(C.magFilter),S.push(C.minFilter),S.push(C.anisotropy),S.push(C.internalFormat),S.push(C.format),S.push(C.type),S.push(C.generateMipmaps),S.push(C.mipmapsAutoUpdate),S.push(C.premultiplyAlpha),S.push(C.flipY),S.push(C.unpackAlignment),S.push(C.colorSpace),S.join()}function we(C,S){let V=i.get(C);if(C.isVideoTexture&&nn(C),C.isRenderTargetTexture===!1&&C.isExternalTexture!==!0&&C.version>0&&V.__version!==C.version){let he=C.image;if(he===null)qe("WebGLRenderer: Texture marked for update but no image data found.");else if(he.complete===!1)qe("WebGLRenderer: Texture marked for update but image is incomplete");else{tn(V,C,S);return}}else C.isExternalTexture&&(V.__webglTexture=C.sourceTexture?C.sourceTexture:null);t.bindTexture(n.TEXTURE_2D,V.__webglTexture,n.TEXTURE0+S)}function De(C,S){let V=i.get(C);if(C.isRenderTargetTexture===!1&&C.version>0&&V.__version!==C.version){tn(V,C,S);return}else C.isExternalTexture&&(V.__webglTexture=C.sourceTexture?C.sourceTexture:null);t.bindTexture(n.TEXTURE_2D_ARRAY,V.__webglTexture,n.TEXTURE0+S)}function Ie(C,S){let V=i.get(C);if(C.isRenderTargetTexture===!1&&C.version>0&&V.__version!==C.version){tn(V,C,S);return}t.bindTexture(n.TEXTURE_3D,V.__webglTexture,n.TEXTURE0+S)}function ge(C,S){let V=i.get(C);if(C.version>0&&V.__version!==C.version){kn(V,C,S);return}t.bindTexture(n.TEXTURE_CUBE_MAP,V.__webglTexture,n.TEXTURE0+S)}let We={[Ei]:n.REPEAT,[Si]:n.CLAMP_TO_EDGE,[Za]:n.MIRRORED_REPEAT},Rt={[jt]:n.NEAREST,[Cf]:n.NEAREST_MIPMAP_NEAREST,[zo]:n.NEAREST_MIPMAP_LINEAR,[Xt]:n.LINEAR,[Al]:n.LINEAR_MIPMAP_NEAREST,[ui]:n.LINEAR_MIPMAP_LINEAR},Ve={[Nf]:n.NEVER,[$h]:n.ALWAYS,[Df]:n.LESS,[Yh]:n.LEQUAL,[Ff]:n.EQUAL,[Jh]:n.GEQUAL,[Uf]:n.GREATER,[Of]:n.NOTEQUAL};function at(C,S){if(S.type===Hn&&e.has("OES_texture_float_linear")===!1&&(S.magFilter===Xt||S.magFilter===Al||S.magFilter===zo||S.magFilter===ui||S.minFilter===Xt||S.minFilter===Al||S.minFilter===zo||S.minFilter===ui)&&qe("WebGLRenderer: Unable to use linear filtering with floating point textures. OES_texture_float_linear not supported on this device."),n.texParameteri(C,n.TEXTURE_WRAP_S,We[S.wrapS]),n.texParameteri(C,n.TEXTURE_WRAP_T,We[S.wrapT]),(C===n.TEXTURE_3D||C===n.TEXTURE_2D_ARRAY)&&n.texParameteri(C,n.TEXTURE_WRAP_R,We[S.wrapR]),n.texParameteri(C,n.TEXTURE_MAG_FILTER,Rt[S.magFilter]),n.texParameteri(C,n.TEXTURE_MIN_FILTER,Rt[S.minFilter]),S.compareFunction&&(n.texParameteri(C,n.TEXTURE_COMPARE_MODE,n.COMPARE_REF_TO_TEXTURE),n.texParameteri(C,n.TEXTURE_COMPARE_FUNC,Ve[S.compareFunction])),e.has("EXT_texture_filter_anisotropic")===!0){if(S.magFilter===jt||S.minFilter!==zo&&S.minFilter!==ui||S.type===Hn&&e.has("OES_texture_float_linear")===!1)return;if(S.anisotropy>1||i.get(S).__currentAnisotropy){let V=e.get("EXT_texture_filter_anisotropic");n.texParameterf(C,V.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(S.anisotropy,s.getMaxAnisotropy())),i.get(S).__currentAnisotropy=S.anisotropy}}}function gt(C,S){let V=!1;C.__webglInit===void 0&&(C.__webglInit=!0,S.addEventListener("dispose",U),L(S));let he=S.source,se=f.get(he);se===void 0&&(se={},f.set(he,se));let xe=Q(S);if(xe!==C.__cacheKey){se[xe]===void 0&&(se[xe]={texture:n.createTexture(),usedTimes:0},o.memory.textures++,V=!0),se[xe].usedTimes++;let Se=se[C.__cacheKey];Se!==void 0&&(se[C.__cacheKey].usedTimes--,Se.usedTimes===0&&q(S)),C.__cacheKey=xe,C.__webglTexture=se[xe].texture}return V}function nt(C,S,V){return Math.floor(Math.floor(C/V)/S)}function en(C,S,V,he){let xe=C.updateRanges;if(xe.length===0)t.texSubImage2D(n.TEXTURE_2D,0,0,0,S.width,S.height,V,he,S.data);else{xe.sort((N,ie)=>N.start-ie.start);let Se=0;for(let N=1;N<xe.length;N++){let ie=xe[Se],j=xe[N],ye=ie.start+ie.count,pe=nt(j.start,S.width,4),ve=nt(ie.start,S.width,4);j.start<=ye+1&&pe===ve&&nt(j.start+j.count-1,S.width,4)===pe?ie.count=Math.max(ie.count,j.start+j.count-ie.start):(++Se,xe[Se]=j)}xe.length=Se+1;let ee=t.getParameter(n.UNPACK_ROW_LENGTH),te=t.getParameter(n.UNPACK_SKIP_PIXELS),_e=t.getParameter(n.UNPACK_SKIP_ROWS);t.pixelStorei(n.UNPACK_ROW_LENGTH,S.width);for(let N=0,ie=xe.length;N<ie;N++){let j=xe[N],ye=Math.floor(j.start/4),pe=Math.ceil(j.count/4),ve=ye%S.width,He=Math.floor(ye/S.width),rt=pe,ue=1;t.pixelStorei(n.UNPACK_SKIP_PIXELS,ve),t.pixelStorei(n.UNPACK_SKIP_ROWS,He),t.texSubImage2D(n.TEXTURE_2D,0,ve,He,rt,ue,V,he,S.data)}C.clearUpdateRanges(),t.pixelStorei(n.UNPACK_ROW_LENGTH,ee),t.pixelStorei(n.UNPACK_SKIP_PIXELS,te),t.pixelStorei(n.UNPACK_SKIP_ROWS,_e)}}function tn(C,S,V){let he=n.TEXTURE_2D;(S.isDataArrayTexture||S.isCompressedArrayTexture)&&(he=n.TEXTURE_2D_ARRAY),S.isData3DTexture&&(he=n.TEXTURE_3D);let se=gt(C,S),xe=S.source;t.bindTexture(he,C.__webglTexture,n.TEXTURE0+V);let Se=i.get(xe);if(xe.version!==Se.__version||se===!0){if(t.activeTexture(n.TEXTURE0+V),(typeof ImageBitmap<"u"&&S.image instanceof ImageBitmap)===!1){let ue=ht.getPrimaries(ht.workingColorSpace),Xe=S.colorSpace===ji?null:ht.getPrimaries(S.colorSpace),it=S.colorSpace===ji||ue===Xe?n.NONE:n.BROWSER_DEFAULT_WEBGL;t.pixelStorei(n.UNPACK_FLIP_Y_WEBGL,S.flipY),t.pixelStorei(n.UNPACK_PREMULTIPLY_ALPHA_WEBGL,S.premultiplyAlpha),t.pixelStorei(n.UNPACK_COLORSPACE_CONVERSION_WEBGL,it)}t.pixelStorei(n.UNPACK_ALIGNMENT,S.unpackAlignment);let te=_(S.image,!1,s.maxTextureSize);te=Je(S,te);let _e=r.convert(S.format,S.colorSpace),N=r.convert(S.type),ie=w(S.internalFormat,_e,N,S.normalized,S.colorSpace,S.isVideoTexture);at(he,S);let j,ye=S.mipmaps,pe=S.isVideoTexture!==!0,ve=Se.__version===void 0||se===!0,He=xe.dataReady,rt=b(S,te);if(S.isDepthTexture)ie=x(S.format===Zi,S.type),ve&&(pe?t.texStorage2D(n.TEXTURE_2D,1,ie,te.width,te.height):t.texImage2D(n.TEXTURE_2D,0,ie,te.width,te.height,0,_e,N,null));else if(S.isDataTexture)if(ye.length>0){pe&&ve&&t.texStorage2D(n.TEXTURE_2D,rt,ie,ye[0].width,ye[0].height);for(let ue=0,Xe=ye.length;ue<Xe;ue++)j=ye[ue],pe?He&&t.texSubImage2D(n.TEXTURE_2D,ue,0,0,j.width,j.height,_e,N,j.data):t.texImage2D(n.TEXTURE_2D,ue,ie,j.width,j.height,0,_e,N,j.data);S.generateMipmaps=!1}else pe?(ve&&t.texStorage2D(n.TEXTURE_2D,rt,ie,te.width,te.height),He&&en(S,te,_e,N)):t.texImage2D(n.TEXTURE_2D,0,ie,te.width,te.height,0,_e,N,te.data);else if(S.isCompressedTexture)if(S.isCompressedArrayTexture){pe&&ve&&t.texStorage3D(n.TEXTURE_2D_ARRAY,rt,ie,ye[0].width,ye[0].height,te.depth);for(let ue=0,Xe=ye.length;ue<Xe;ue++)if(j=ye[ue],S.format!==Nn)if(_e!==null)if(pe){if(He)if(S.layerUpdates.size>0){let it=su(j.width,j.height,S.format,S.type);for(let Ae of S.layerUpdates){let Mt=j.data.subarray(Ae*it/j.data.BYTES_PER_ELEMENT,(Ae+1)*it/j.data.BYTES_PER_ELEMENT);t.compressedTexSubImage3D(n.TEXTURE_2D_ARRAY,ue,0,0,Ae,j.width,j.height,1,_e,Mt)}}else t.compressedTexSubImage3D(n.TEXTURE_2D_ARRAY,ue,0,0,0,j.width,j.height,te.depth,_e,j.data)}else t.compressedTexImage3D(n.TEXTURE_2D_ARRAY,ue,ie,j.width,j.height,te.depth,0,j.data,0,0);else qe("WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()");else pe?He&&t.texSubImage3D(n.TEXTURE_2D_ARRAY,ue,0,0,0,j.width,j.height,te.depth,_e,N,j.data):t.texImage3D(n.TEXTURE_2D_ARRAY,ue,ie,j.width,j.height,te.depth,0,_e,N,j.data);S.layerUpdates.size>0&&S.clearLayerUpdates()}else{pe&&ve&&t.texStorage2D(n.TEXTURE_2D,rt,ie,ye[0].width,ye[0].height);for(let ue=0,Xe=ye.length;ue<Xe;ue++)j=ye[ue],S.format!==Nn?_e!==null?pe?He&&t.compressedTexSubImage2D(n.TEXTURE_2D,ue,0,0,j.width,j.height,_e,j.data):t.compressedTexImage2D(n.TEXTURE_2D,ue,ie,j.width,j.height,0,j.data):qe("WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()"):pe?He&&t.texSubImage2D(n.TEXTURE_2D,ue,0,0,j.width,j.height,_e,N,j.data):t.texImage2D(n.TEXTURE_2D,ue,ie,j.width,j.height,0,_e,N,j.data)}else if(S.isDataArrayTexture)if(pe){if(ve&&t.texStorage3D(n.TEXTURE_2D_ARRAY,rt,ie,te.width,te.height,te.depth),He)if(S.layerUpdates.size>0){let ue=su(te.width,te.height,S.format,S.type);for(let Xe of S.layerUpdates){let it=te.data.subarray(Xe*ue/te.data.BYTES_PER_ELEMENT,(Xe+1)*ue/te.data.BYTES_PER_ELEMENT);t.texSubImage3D(n.TEXTURE_2D_ARRAY,0,0,0,Xe,te.width,te.height,1,_e,N,it)}S.clearLayerUpdates()}else t.texSubImage3D(n.TEXTURE_2D_ARRAY,0,0,0,0,te.width,te.height,te.depth,_e,N,te.data)}else t.texImage3D(n.TEXTURE_2D_ARRAY,0,ie,te.width,te.height,te.depth,0,_e,N,te.data);else if(S.isData3DTexture)pe?(ve&&t.texStorage3D(n.TEXTURE_3D,rt,ie,te.width,te.height,te.depth),He&&t.texSubImage3D(n.TEXTURE_3D,0,0,0,0,te.width,te.height,te.depth,_e,N,te.data)):t.texImage3D(n.TEXTURE_3D,0,ie,te.width,te.height,te.depth,0,_e,N,te.data);else if(S.isFramebufferTexture){if(ve)if(pe)t.texStorage2D(n.TEXTURE_2D,rt,ie,te.width,te.height);else{let ue=te.width,Xe=te.height;for(let it=0;it<rt;it++)t.texImage2D(n.TEXTURE_2D,it,ie,ue,Xe,0,_e,N,null),ue>>=1,Xe>>=1}}else if(S.isHTMLTexture){if("texElementImage2D"in n){let ue=n.canvas;if(ue.hasAttribute("layoutsubtree")||ue.setAttribute("layoutsubtree","true"),te.parentNode!==ue){ue.appendChild(te),d.add(S),ue.onpaint=Xe=>{let it=Xe.changedElements;for(let Ae of d)it.includes(Ae.image)&&(Ae.needsUpdate=!0)},ue.requestPaint();return}if(n.texElementImage2D.length===3)n.texElementImage2D(n.TEXTURE_2D,n.RGBA8,te);else{let it=n.RGBA,Ae=n.RGBA,Mt=n.UNSIGNED_BYTE;n.texElementImage2D(n.TEXTURE_2D,0,it,Ae,Mt,te)}n.texParameteri(n.TEXTURE_2D,n.TEXTURE_MIN_FILTER,n.LINEAR),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_WRAP_S,n.CLAMP_TO_EDGE),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_WRAP_T,n.CLAMP_TO_EDGE)}}else if(ye.length>0){if(pe&&ve){let ue=et(ye[0]);t.texStorage2D(n.TEXTURE_2D,rt,ie,ue.width,ue.height)}for(let ue=0,Xe=ye.length;ue<Xe;ue++)j=ye[ue],pe?He&&t.texSubImage2D(n.TEXTURE_2D,ue,0,0,_e,N,j):t.texImage2D(n.TEXTURE_2D,ue,ie,_e,N,j);S.generateMipmaps=!1}else if(pe){if(ve){let ue=et(te);t.texStorage2D(n.TEXTURE_2D,rt,ie,ue.width,ue.height)}He&&t.texSubImage2D(n.TEXTURE_2D,0,0,0,_e,N,te)}else t.texImage2D(n.TEXTURE_2D,0,ie,_e,N,te);T(S)&&S.mipmapsAutoUpdate===!0&&y(he),Se.__version=xe.version,S.onUpdate&&S.onUpdate(S)}C.__version=S.version}function kn(C,S,V){if(S.image.length!==6)return;let he=gt(C,S),se=S.source;t.bindTexture(n.TEXTURE_CUBE_MAP,C.__webglTexture,n.TEXTURE0+V);let xe=i.get(se);if(se.version!==xe.__version||he===!0){t.activeTexture(n.TEXTURE0+V);let Se=ht.getPrimaries(ht.workingColorSpace),ee=S.colorSpace===ji?null:ht.getPrimaries(S.colorSpace),te=S.colorSpace===ji||Se===ee?n.NONE:n.BROWSER_DEFAULT_WEBGL;t.pixelStorei(n.UNPACK_FLIP_Y_WEBGL,S.flipY),t.pixelStorei(n.UNPACK_PREMULTIPLY_ALPHA_WEBGL,S.premultiplyAlpha),t.pixelStorei(n.UNPACK_ALIGNMENT,S.unpackAlignment),t.pixelStorei(n.UNPACK_COLORSPACE_CONVERSION_WEBGL,te);let _e=S.isCompressedTexture||S.image[0].isCompressedTexture,N=S.image[0]&&S.image[0].isDataTexture,ie=[];for(let Ae=0;Ae<6;Ae++)!_e&&!N?ie[Ae]=_(S.image[Ae],!0,s.maxCubemapSize):ie[Ae]=N?S.image[Ae].image:S.image[Ae],ie[Ae]=Je(S,ie[Ae]);let j=ie[0],ye=r.convert(S.format,S.colorSpace),pe=r.convert(S.type),ve=w(S.internalFormat,ye,pe,S.normalized,S.colorSpace),He=S.isVideoTexture!==!0,rt=xe.__version===void 0||he===!0,ue=se.dataReady,Xe=b(S,j);at(n.TEXTURE_CUBE_MAP,S);let it;if(S.isDepthTexture){if(ve=x(S.format===Zi,S.type),rt)if(He)t.texStorage2D(n.TEXTURE_CUBE_MAP,1,ve,j.width,j.height);else for(let Ae=0;Ae<6;Ae++)t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,0,ve,j.width,j.height,0,ye,pe,null)}else if(_e){He&&rt&&t.texStorage2D(n.TEXTURE_CUBE_MAP,Xe,ve,j.width,j.height);for(let Ae=0;Ae<6;Ae++){it=ie[Ae].mipmaps;for(let Mt=0;Mt<it.length;Mt++){let ln=it[Mt];S.format!==Nn?ye!==null?He?ue&&t.compressedTexSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt,0,0,ln.width,ln.height,ye,ln.data):t.compressedTexImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt,ve,ln.width,ln.height,0,ln.data):qe("WebGLRenderer: Attempt to load unsupported compressed texture format in .setTextureCube()"):He?ue&&t.texSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt,0,0,ln.width,ln.height,ye,pe,ln.data):t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt,ve,ln.width,ln.height,0,ye,pe,ln.data)}}}else{if(it=S.mipmaps,He&&rt){it.length>0&&Xe++;let Ae=et(ie[0]);t.texStorage2D(n.TEXTURE_CUBE_MAP,Xe,ve,Ae.width,Ae.height)}for(let Ae=0;Ae<6;Ae++)if(N){He?ue&&t.texSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,0,0,0,ie[Ae].width,ie[Ae].height,ye,pe,ie[Ae].data):t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,0,ve,ie[Ae].width,ie[Ae].height,0,ye,pe,ie[Ae].data);for(let Mt=0;Mt<it.length;Mt++){let is=it[Mt].image[Ae].image;He?ue&&t.texSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt+1,0,0,is.width,is.height,ye,pe,is.data):t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt+1,ve,is.width,is.height,0,ye,pe,is.data)}}else{He?ue&&t.texSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,0,0,0,ye,pe,ie[Ae]):t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,0,ve,ye,pe,ie[Ae]);for(let Mt=0;Mt<it.length;Mt++){let ln=it[Mt];He?ue&&t.texSubImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt+1,0,0,ye,pe,ln.image[Ae]):t.texImage2D(n.TEXTURE_CUBE_MAP_POSITIVE_X+Ae,Mt+1,ve,ye,pe,ln.image[Ae])}}}T(S)&&S.mipmapsAutoUpdate===!0&&y(n.TEXTURE_CUBE_MAP),xe.__version=se.version,S.onUpdate&&S.onUpdate(S)}C.__version=S.version}function zt(C,S,V,he,se,xe){let Se=r.convert(V.format,V.colorSpace),ee=r.convert(V.type),te=w(V.internalFormat,Se,ee,V.normalized,V.colorSpace),_e=i.get(S),N=i.get(V);if(N.__renderTarget=S,!_e.__hasExternalTextures){let ie=Math.max(1,S.width>>xe),j=Math.max(1,S.height>>xe);se===n.TEXTURE_3D||se===n.TEXTURE_2D_ARRAY?t.texImage3D(se,xe,te,ie,j,S.depth,0,Se,ee,null):t.texImage2D(se,xe,te,ie,j,0,Se,ee,null)}t.bindFramebuffer(n.FRAMEBUFFER,C),Te(S)?a.framebufferTexture2DMultisampleEXT(n.FRAMEBUFFER,he,se,N.__webglTexture,0,Bt(S)):(se===n.TEXTURE_2D||se>=n.TEXTURE_CUBE_MAP_POSITIVE_X&&se<=n.TEXTURE_CUBE_MAP_NEGATIVE_Z)&&n.framebufferTexture2D(n.FRAMEBUFFER,he,se,N.__webglTexture,xe),t.bindFramebuffer(n.FRAMEBUFFER,null)}function Mi(C,S,V){if(n.bindRenderbuffer(n.RENDERBUFFER,C),S.depthBuffer){let he=S.depthTexture,se=he&&he.isDepthTexture?he.type:null,xe=x(S.stencilBuffer,se),Se=S.stencilBuffer?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT;Te(S)?a.renderbufferStorageMultisampleEXT(n.RENDERBUFFER,Bt(S),xe,S.width,S.height):V?n.renderbufferStorageMultisample(n.RENDERBUFFER,Bt(S),xe,S.width,S.height):n.renderbufferStorage(n.RENDERBUFFER,xe,S.width,S.height),n.framebufferRenderbuffer(n.FRAMEBUFFER,Se,n.RENDERBUFFER,C)}else{let he=S.textures;for(let se=0;se<he.length;se++){let xe=he[se],Se=r.convert(xe.format,xe.colorSpace),ee=r.convert(xe.type),te=w(xe.internalFormat,Se,ee,xe.normalized,xe.colorSpace);Te(S)?a.renderbufferStorageMultisampleEXT(n.RENDERBUFFER,Bt(S),te,S.width,S.height):V?n.renderbufferStorageMultisample(n.RENDERBUFFER,Bt(S),te,S.width,S.height):n.renderbufferStorage(n.RENDERBUFFER,te,S.width,S.height)}}n.bindRenderbuffer(n.RENDERBUFFER,null)}function an(C,S,V){let he=S.isWebGLCubeRenderTarget===!0;if(t.bindFramebuffer(n.FRAMEBUFFER,C),!(S.depthTexture&&S.depthTexture.isDepthTexture))throw new Error("THREE.WebGLTextures: renderTarget.depthTexture must be an instance of THREE.DepthTexture.");let se=i.get(S.depthTexture);se.__renderTarget=S;let xe=he?S.depthTexture.image[0]:S.depthTexture.image;(!se.__webglTexture||xe.width!==S.width||xe.height!==S.height)&&(xe.width=S.width,xe.height=S.height,S.depthTexture.needsUpdate=!0),he?ge(S.depthTexture,0):we(S.depthTexture,0);let Se=se.__webglTexture,ee=Bt(S),te=he?n.TEXTURE_CUBE_MAP_POSITIVE_X+V:n.TEXTURE_2D,_e=S.depthTexture.format===Zi?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT;if(S.depthTexture.format===Vi)Te(S)?a.framebufferTexture2DMultisampleEXT(n.FRAMEBUFFER,_e,te,Se,0,ee):n.framebufferTexture2D(n.FRAMEBUFFER,_e,te,Se,0);else if(S.depthTexture.format===Zi)Te(S)?a.framebufferTexture2DMultisampleEXT(n.FRAMEBUFFER,_e,te,Se,0,ee):n.framebufferTexture2D(n.FRAMEBUFFER,_e,te,Se,0);else throw new Error("THREE.WebGLTextures: Unknown depthTexture format.")}function ni(C){let S=i.get(C),V=C.isWebGLCubeRenderTarget===!0;if(S.__boundDepthTexture!==C.depthTexture){let he=C.depthTexture;if(S.__depthDisposeCallback&&S.__depthDisposeCallback(),he){let se=()=>{delete S.__boundDepthTexture,delete S.__depthDisposeCallback,he.removeEventListener("dispose",se)};he.addEventListener("dispose",se),S.__depthDisposeCallback=se}S.__boundDepthTexture=he}if(C.depthTexture&&!S.__autoAllocateDepthBuffer)if(V)for(let he=0;he<6;he++)an(S.__webglFramebuffer[he],C,he);else C.texture.mipmaps.length>0?an(S.__webglFramebuffer[0],C,0):an(S.__webglFramebuffer,C,0);else if(V){S.__webglDepthbuffer=[];for(let he=0;he<6;he++)if(t.bindFramebuffer(n.FRAMEBUFFER,S.__webglFramebuffer[he]),S.__webglDepthbuffer[he]===void 0)S.__webglDepthbuffer[he]=n.createRenderbuffer(),Mi(S.__webglDepthbuffer[he],C,!1);else{let se=C.stencilBuffer?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT,xe=S.__webglDepthbuffer[he];n.bindRenderbuffer(n.RENDERBUFFER,xe),n.framebufferRenderbuffer(n.FRAMEBUFFER,se,n.RENDERBUFFER,xe)}}else if(C.texture.mipmaps.length>0?t.bindFramebuffer(n.FRAMEBUFFER,S.__webglFramebuffer[0]):t.bindFramebuffer(n.FRAMEBUFFER,S.__webglFramebuffer),S.__webglDepthbuffer===void 0)S.__webglDepthbuffer=n.createRenderbuffer(),Mi(S.__webglDepthbuffer,C,!1);else{let se=C.stencilBuffer?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT,xe=S.__webglDepthbuffer;n.bindRenderbuffer(n.RENDERBUFFER,xe),n.framebufferRenderbuffer(n.FRAMEBUFFER,se,n.RENDERBUFFER,xe)}t.bindFramebuffer(n.FRAMEBUFFER,null)}function ii(C,S,V){let he=i.get(C);S!==void 0&&zt(he.__webglFramebuffer,C,C.texture,n.COLOR_ATTACHMENT0,n.TEXTURE_2D,0),V!==void 0&&ni(C)}function si(C){let S=C.texture,V=i.get(C),he=i.get(S);C.addEventListener("dispose",k),L(C);let se=C.textures,xe=C.isWebGLCubeRenderTarget===!0,Se=se.length>1;if(Se||(he.__webglTexture===void 0&&(he.__webglTexture=n.createTexture()),he.__version=S.version,o.memory.textures++),xe){V.__webglFramebuffer=[];for(let ee=0;ee<6;ee++)if(S.mipmaps.length>0){V.__webglFramebuffer[ee]=[];for(let te=0;te<S.mipmaps.length;te++)V.__webglFramebuffer[ee][te]=n.createFramebuffer()}else V.__webglFramebuffer[ee]=n.createFramebuffer()}else{if(S.mipmaps.length>0){V.__webglFramebuffer=[];for(let ee=0;ee<S.mipmaps.length;ee++)V.__webglFramebuffer[ee]=n.createFramebuffer()}else V.__webglFramebuffer=n.createFramebuffer();if(Se)for(let ee=0,te=se.length;ee<te;ee++){let _e=i.get(se[ee]);_e.__webglTexture===void 0&&(_e.__webglTexture=n.createTexture(),o.memory.textures++)}if(C.samples>0&&Te(C)===!1){V.__webglMultisampledFramebuffer=n.createFramebuffer(),V.__webglColorRenderbuffer=[],t.bindFramebuffer(n.FRAMEBUFFER,V.__webglMultisampledFramebuffer);for(let ee=0;ee<se.length;ee++){let te=se[ee];V.__webglColorRenderbuffer[ee]=n.createRenderbuffer(),n.bindRenderbuffer(n.RENDERBUFFER,V.__webglColorRenderbuffer[ee]);let _e=r.convert(te.format,te.colorSpace),N=r.convert(te.type),ie=w(te.internalFormat,_e,N,te.normalized,te.colorSpace,C.isXRRenderTarget===!0),j=Bt(C);n.renderbufferStorageMultisample(n.RENDERBUFFER,j,ie,C.width,C.height),n.framebufferRenderbuffer(n.FRAMEBUFFER,n.COLOR_ATTACHMENT0+ee,n.RENDERBUFFER,V.__webglColorRenderbuffer[ee])}n.bindRenderbuffer(n.RENDERBUFFER,null),C.depthBuffer&&(V.__webglDepthRenderbuffer=n.createRenderbuffer(),Mi(V.__webglDepthRenderbuffer,C,!0)),t.bindFramebuffer(n.FRAMEBUFFER,null)}}if(xe){t.bindTexture(n.TEXTURE_CUBE_MAP,he.__webglTexture),at(n.TEXTURE_CUBE_MAP,S);for(let ee=0;ee<6;ee++)if(S.mipmaps.length>0)for(let te=0;te<S.mipmaps.length;te++)zt(V.__webglFramebuffer[ee][te],C,S,n.COLOR_ATTACHMENT0,n.TEXTURE_CUBE_MAP_POSITIVE_X+ee,te);else zt(V.__webglFramebuffer[ee],C,S,n.COLOR_ATTACHMENT0,n.TEXTURE_CUBE_MAP_POSITIVE_X+ee,0);T(S)?y(n.TEXTURE_CUBE_MAP):S.mipmaps.length>0&&n.texParameteri(n.TEXTURE_CUBE_MAP,n.TEXTURE_MAX_LEVEL,S.mipmaps.length-1),t.unbindTexture()}else if(Se){for(let ee=0,te=se.length;ee<te;ee++){let _e=se[ee],N=i.get(_e),ie=n.TEXTURE_2D;(C.isWebGL3DRenderTarget||C.isWebGLArrayRenderTarget)&&(ie=C.isWebGL3DRenderTarget?n.TEXTURE_3D:n.TEXTURE_2D_ARRAY),t.bindTexture(ie,N.__webglTexture),at(ie,_e),zt(V.__webglFramebuffer,C,_e,n.COLOR_ATTACHMENT0+ee,ie,0),T(_e)&&y(ie)}t.unbindTexture()}else{let ee=n.TEXTURE_2D;if((C.isWebGL3DRenderTarget||C.isWebGLArrayRenderTarget)&&(ee=C.isWebGL3DRenderTarget?n.TEXTURE_3D:n.TEXTURE_2D_ARRAY),t.bindTexture(ee,he.__webglTexture),at(ee,S),S.mipmaps.length>0)for(let te=0;te<S.mipmaps.length;te++)zt(V.__webglFramebuffer[te],C,S,n.COLOR_ATTACHMENT0,ee,te);else zt(V.__webglFramebuffer,C,S,n.COLOR_ATTACHMENT0,ee,0);T(S)?y(ee):S.mipmaps.length>0&&n.texParameteri(ee,n.TEXTURE_MAX_LEVEL,S.mipmaps.length-1),t.unbindTexture()}C.depthBuffer&&ni(C)}function z(C){let S=C.textures;for(let V=0,he=S.length;V<he;V++){let se=S[V];if(T(se)&&se.mipmapsAutoUpdate===!0){let xe=A(C),Se=i.get(se).__webglTexture;t.bindTexture(xe,Se),y(xe),t.unbindTexture()}}}let ri=[];function Ot(C){if(C.samples>0){if(Te(C)===!1){let S=C.textures,V=C.width,he=C.height,se=n.COLOR_BUFFER_BIT,xe=C.stencilBuffer?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT,Se=i.get(C),ee=S.length>1;if(ee)for(let _e=0;_e<S.length;_e++)t.bindFramebuffer(n.FRAMEBUFFER,Se.__webglMultisampledFramebuffer),n.framebufferRenderbuffer(n.FRAMEBUFFER,n.COLOR_ATTACHMENT0+_e,n.RENDERBUFFER,null),t.bindFramebuffer(n.FRAMEBUFFER,Se.__webglFramebuffer),n.framebufferTexture2D(n.DRAW_FRAMEBUFFER,n.COLOR_ATTACHMENT0+_e,n.TEXTURE_2D,null,0);t.bindFramebuffer(n.READ_FRAMEBUFFER,Se.__webglMultisampledFramebuffer),C.texture.mipmaps.length>0?t.bindFramebuffer(n.DRAW_FRAMEBUFFER,Se.__webglFramebuffer[0]):t.bindFramebuffer(n.DRAW_FRAMEBUFFER,Se.__webglFramebuffer);for(let _e=0;_e<S.length;_e++){if(C.resolveDepthBuffer&&(C.depthBuffer&&(se|=n.DEPTH_BUFFER_BIT),C.stencilBuffer&&C.resolveStencilBuffer&&(se|=n.STENCIL_BUFFER_BIT)),ee){n.framebufferRenderbuffer(n.READ_FRAMEBUFFER,n.COLOR_ATTACHMENT0,n.RENDERBUFFER,Se.__webglColorRenderbuffer[_e]);let N=i.get(S[_e]).__webglTexture;n.framebufferTexture2D(n.DRAW_FRAMEBUFFER,n.COLOR_ATTACHMENT0,n.TEXTURE_2D,N,0)}n.blitFramebuffer(0,0,V,he,0,0,V,he,se,n.NEAREST),l===!0&&(ri.length=0,ri.push(n.COLOR_ATTACHMENT0+_e),C.depthBuffer&&C.storeMultisampledDepthBuffer===!1&&ri.push(xe),n.invalidateFramebuffer(n.READ_FRAMEBUFFER,ri))}if(t.bindFramebuffer(n.READ_FRAMEBUFFER,null),t.bindFramebuffer(n.DRAW_FRAMEBUFFER,null),ee)for(let _e=0;_e<S.length;_e++){t.bindFramebuffer(n.FRAMEBUFFER,Se.__webglMultisampledFramebuffer),n.framebufferRenderbuffer(n.FRAMEBUFFER,n.COLOR_ATTACHMENT0+_e,n.RENDERBUFFER,Se.__webglColorRenderbuffer[_e]);let N=i.get(S[_e]).__webglTexture;t.bindFramebuffer(n.FRAMEBUFFER,Se.__webglFramebuffer),n.framebufferTexture2D(n.DRAW_FRAMEBUFFER,n.COLOR_ATTACHMENT0+_e,n.TEXTURE_2D,N,0)}t.bindFramebuffer(n.DRAW_FRAMEBUFFER,Se.__webglMultisampledFramebuffer)}else if(C.depthBuffer&&C.storeMultisampledDepthBuffer===!1&&l){let S=C.stencilBuffer?n.DEPTH_STENCIL_ATTACHMENT:n.DEPTH_ATTACHMENT;n.invalidateFramebuffer(n.DRAW_FRAMEBUFFER,[S])}}}function Bt(C){return Math.min(s.maxSamples,C.samples)}function Te(C){let S=i.get(C);return C.samples>0&&e.has("WEBGL_multisampled_render_to_texture")===!0&&S.__useRenderToTexture!==!1}function nn(C){let S=o.render.frame;h.get(C)!==S&&(h.set(C,S),C.update())}function Je(C,S){let V=C.colorSpace,he=C.format,se=C.type;return C.isCompressedTexture===!0||C.isVideoTexture===!0||V!==fo&&V!==ji&&(ht.getTransfer(V)===vt?(he!==Nn||se!==zn)&&qe("WebGLTextures: sRGB encoded textures have to use RGBAFormat and UnsignedByteType."):je("WebGLTextures: Unsupported texture color space:",V)),S}function et(C){return typeof HTMLImageElement<"u"&&C instanceof HTMLImageElement?(c.width=C.naturalWidth||C.width,c.height=C.naturalHeight||C.height):typeof VideoFrame<"u"&&C instanceof VideoFrame?(c.width=C.displayWidth,c.height=C.displayHeight):(c.width=C.width,c.height=C.height),c}this.allocateTextureUnit=Ge,this.resetTextureUnits=ne,this.getTextureUnits=oe,this.setTextureUnits=Le,this.setTexture2D=we,this.setTexture2DArray=De,this.setTexture3D=Ie,this.setTextureCube=ge,this.rebindTextures=ii,this.setupRenderTarget=si,this.updateRenderTargetMipmap=z,this.updateMultisampleRenderTarget=Ot,this.setupDepthRenderbuffer=ni,this.setupFrameBufferTexture=zt,this.useMultisampledRTT=Te,this.dispose=X}function By(n,e){function t(i,s=ji){let r,o=ht.getTransfer(s);if(i===zn)return n.UNSIGNED_BYTE;if(i===Cl)return n.UNSIGNED_SHORT_4_4_4_4;if(i===Pl)return n.UNSIGNED_SHORT_5_5_5_1;if(i===Gh)return n.UNSIGNED_INT_5_9_9_9_REV;if(i===Wh)return n.UNSIGNED_INT_10F_11F_11F_REV;if(i===Hh)return n.BYTE;if(i===Vh)return n.SHORT;if(i===Dr)return n.UNSIGNED_SHORT;if(i===Rl)return n.INT;if(i===xi)return n.UNSIGNED_INT;if(i===Hn)return n.FLOAT;if(i===Qt)return n.HALF_FLOAT;if(i===Xh)return n.ALPHA;if(i===qh)return n.RGB;if(i===Nn)return n.RGBA;if(i===Vi)return n.DEPTH_COMPONENT;if(i===Zi)return n.DEPTH_STENCIL;if(i===Il)return n.RED;if(i===Ll)return n.RED_INTEGER;if(i===_s)return n.RG;if(i===Nl)return n.RG_INTEGER;if(i===Dl)return n.RGBA_INTEGER;if(i===Ho||i===Vo||i===Go||i===Wo)if(o===vt)if(r=e.get("WEBGL_compressed_texture_s3tc_srgb"),r!==null){if(i===Ho)return r.COMPRESSED_SRGB_S3TC_DXT1_EXT;if(i===Vo)return r.COMPRESSED_SRGB_ALPHA_S3TC_DXT1_EXT;if(i===Go)return r.COMPRESSED_SRGB_ALPHA_S3TC_DXT3_EXT;if(i===Wo)return r.COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT}else return null;else if(r=e.get("WEBGL_compressed_texture_s3tc"),r!==null){if(i===Ho)return r.COMPRESSED_RGB_S3TC_DXT1_EXT;if(i===Vo)return r.COMPRESSED_RGBA_S3TC_DXT1_EXT;if(i===Go)return r.COMPRESSED_RGBA_S3TC_DXT3_EXT;if(i===Wo)return r.COMPRESSED_RGBA_S3TC_DXT5_EXT}else return null;if(i===Fl||i===Ul||i===Ol||i===Bl)if(r=e.get("WEBGL_compressed_texture_pvrtc"),r!==null){if(i===Fl)return r.COMPRESSED_RGB_PVRTC_4BPPV1_IMG;if(i===Ul)return r.COMPRESSED_RGB_PVRTC_2BPPV1_IMG;if(i===Ol)return r.COMPRESSED_RGBA_PVRTC_4BPPV1_IMG;if(i===Bl)return r.COMPRESSED_RGBA_PVRTC_2BPPV1_IMG}else return null;if(i===kl||i===zl||i===Hl||i===Vl||i===Gl||i===Xo||i===Wl)if(r=e.get("WEBGL_compressed_texture_etc"),r!==null){if(i===kl||i===zl)return o===vt?r.COMPRESSED_SRGB8_ETC2:r.COMPRESSED_RGB8_ETC2;if(i===Hl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ETC2_EAC:r.COMPRESSED_RGBA8_ETC2_EAC;if(i===Vl)return r.COMPRESSED_R11_EAC;if(i===Gl)return r.COMPRESSED_SIGNED_R11_EAC;if(i===Xo)return r.COMPRESSED_RG11_EAC;if(i===Wl)return r.COMPRESSED_SIGNED_RG11_EAC}else return null;if(i===Xl||i===ql||i===Yl||i===Jl||i===$l||i===Zl||i===jl||i===Kl||i===Ql||i===ec||i===tc||i===nc||i===ic||i===sc)if(r=e.get("WEBGL_compressed_texture_astc"),r!==null){if(i===Xl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_4x4_KHR:r.COMPRESSED_RGBA_ASTC_4x4_KHR;if(i===ql)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_5x4_KHR:r.COMPRESSED_RGBA_ASTC_5x4_KHR;if(i===Yl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_5x5_KHR:r.COMPRESSED_RGBA_ASTC_5x5_KHR;if(i===Jl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_6x5_KHR:r.COMPRESSED_RGBA_ASTC_6x5_KHR;if(i===$l)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_6x6_KHR:r.COMPRESSED_RGBA_ASTC_6x6_KHR;if(i===Zl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_8x5_KHR:r.COMPRESSED_RGBA_ASTC_8x5_KHR;if(i===jl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_8x6_KHR:r.COMPRESSED_RGBA_ASTC_8x6_KHR;if(i===Kl)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_8x8_KHR:r.COMPRESSED_RGBA_ASTC_8x8_KHR;if(i===Ql)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_10x5_KHR:r.COMPRESSED_RGBA_ASTC_10x5_KHR;if(i===ec)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_10x6_KHR:r.COMPRESSED_RGBA_ASTC_10x6_KHR;if(i===tc)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_10x8_KHR:r.COMPRESSED_RGBA_ASTC_10x8_KHR;if(i===nc)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_10x10_KHR:r.COMPRESSED_RGBA_ASTC_10x10_KHR;if(i===ic)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_12x10_KHR:r.COMPRESSED_RGBA_ASTC_12x10_KHR;if(i===sc)return o===vt?r.COMPRESSED_SRGB8_ALPHA8_ASTC_12x12_KHR:r.COMPRESSED_RGBA_ASTC_12x12_KHR}else return null;if(i===rc||i===oc||i===ac)if(r=e.get("EXT_texture_compression_bptc"),r!==null){if(i===rc)return o===vt?r.COMPRESSED_SRGB_ALPHA_BPTC_UNORM_EXT:r.COMPRESSED_RGBA_BPTC_UNORM_EXT;if(i===oc)return r.COMPRESSED_RGB_BPTC_SIGNED_FLOAT_EXT;if(i===ac)return r.COMPRESSED_RGB_BPTC_UNSIGNED_FLOAT_EXT}else return null;if(i===lc||i===cc||i===qo||i===hc)if(r=e.get("EXT_texture_compression_rgtc"),r!==null){if(i===lc)return r.COMPRESSED_RED_RGTC1_EXT;if(i===cc)return r.COMPRESSED_SIGNED_RED_RGTC1_EXT;if(i===qo)return r.COMPRESSED_RED_GREEN_RGTC2_EXT;if(i===hc)return r.COMPRESSED_SIGNED_RED_GREEN_RGTC2_EXT}else return null;return i===er?n.UNSIGNED_INT_24_8:n[i]!==void 0?n[i]:null}return{convert:t}}var ky=`
void main() {

	gl_Position = vec4( position, 1.0 );

}`,zy=`
uniform sampler2DArray depthColor;
uniform float depthWidth;
uniform float depthHeight;

void main() {

	vec2 coord = vec2( gl_FragCoord.x / depthWidth, gl_FragCoord.y / depthHeight );

	if ( coord.x >= 1.0 ) {

		gl_FragDepth = texture( depthColor, vec3( coord.x - 1.0, coord.y, 1 ) ).r;

	} else {

		gl_FragDepth = texture( depthColor, vec3( coord.x, coord.y, 0 ) ).r;

	}

}`,fu=class{constructor(){this.texture=null,this.mesh=null,this.depthNear=0,this.depthFar=0}init(e,t){if(this.texture===null){let i=new wo(e.texture);(e.depthNear!==t.depthNear||e.depthFar!==t.depthFar)&&(this.depthNear=e.depthNear,this.depthFar=e.depthFar),this.texture=i}}getMesh(e){if(this.texture!==null&&this.mesh===null){let t=e.cameras[0].viewport,i=new It({vertexShader:ky,fragmentShader:zy,uniforms:{depthColor:{value:this.texture},depthWidth:{value:t.z},depthHeight:{value:t.w}}});this.mesh=new me(new Ri(20,20),i)}return this.mesh}reset(){this.texture=null,this.mesh=null}getDepthTexture(){return this.texture}},pu=class extends wi{constructor(e,t){super();let i=this,s=null,r=1,o=null,a="local-floor",l=1,c=null,h=null,d=null,u=null,f=null,p=null,v=typeof XRWebGLBinding<"u",g=new fu,m={},_=t.getContextAttributes(),T=null,y=null,A=[],w=[],x=new ce,b=null,L=null,P=new St;P.viewport=new ct;let U=new St;U.viewport=new ct;let k=[P,U],W=new El,I=null,X=null;this.cameraAutoUpdate=!0,this.enabled=!1,this.isPresenting=!1,this.getController=function(Q){let we=A[Q];return we===void 0&&(we=new Tr,A[Q]=we),we.getTargetRaySpace()},this.getControllerGrip=function(Q){let we=A[Q];return we===void 0&&(we=new Tr,A[Q]=we),we.getGripSpace()},this.getHand=function(Q){let we=A[Q];return we===void 0&&(we=new Tr,A[Q]=we),we.getHandSpace()};function J(Q){let we=w.indexOf(Q.inputSource);if(we===-1)return;let De=A[we];De!==void 0&&(De.update(Q.inputSource,Q.frame,c||o),De.dispatchEvent({type:Q.type,data:Q.inputSource}))}function q(){s.removeEventListener("select",J),s.removeEventListener("selectstart",J),s.removeEventListener("selectend",J),s.removeEventListener("squeeze",J),s.removeEventListener("squeezestart",J),s.removeEventListener("squeezeend",J),s.removeEventListener("end",q),s.removeEventListener("inputsourceschange",re);for(let Q=0;Q<A.length;Q++){let we=w[Q];we!==null&&(w[Q]=null,A[Q].disconnect(we))}I=null,X=null,g.reset();for(let Q in m)delete m[Q];if(e.setRenderTarget(T),f=null,u=null,d=null,s=null,y=null,Ge.stop(),i.isPresenting=!1,e.setPixelRatio(b),e.setSize(x.width,x.height,!1),L!==null){let Q=L.camera;Q.fov=L.fov,Q.zoom=L.zoom,Q.updateProjectionMatrix(),L=null}i.dispatchEvent({type:"sessionend"})}this.setFramebufferScaleFactor=function(Q){r=Q,i.isPresenting===!0&&qe("WebXRManager: Cannot change framebuffer scale while presenting.")},this.setReferenceSpaceType=function(Q){a=Q,i.isPresenting===!0&&qe("WebXRManager: Cannot change reference space type while presenting.")},this.getReferenceSpace=function(){return c||o},this.setReferenceSpace=function(Q){c=Q},this.getBaseLayer=function(){return u!==null?u:f},this.getBinding=function(){return d===null&&v&&(d=new XRWebGLBinding(s,t)),d},this.getFrame=function(){return p},this.getSession=function(){return s},this.setSession=async function(Q){if(s=Q,s!==null){if(T=e.getRenderTarget(),s.addEventListener("select",J),s.addEventListener("selectstart",J),s.addEventListener("selectend",J),s.addEventListener("squeeze",J),s.addEventListener("squeezestart",J),s.addEventListener("squeezeend",J),s.addEventListener("end",q),s.addEventListener("inputsourceschange",re),_.xrCompatible!==!0&&await t.makeXRCompatible(),b=e.getPixelRatio(),e.getSize(x),v&&"createProjectionLayer"in XRWebGLBinding.prototype){let De=null,Ie=null,ge=null;_.depth&&(ge=_.stencil?t.DEPTH24_STENCIL8:t.DEPTH_COMPONENT24,De=_.stencil?Zi:Vi,Ie=_.stencil?er:xi);let We={colorFormat:t.RGBA8,depthFormat:ge,scaleFactor:r};d=this.getBinding(),u=d.createProjectionLayer(We),s.updateRenderState({layers:[u]}),e.setPixelRatio(1),e.setSize(u.textureWidth,u.textureHeight,!1),y=new sn(u.textureWidth,u.textureHeight,{format:Nn,type:zn,depthTexture:new Wi(u.textureWidth,u.textureHeight,Ie,void 0,void 0,void 0,void 0,void 0,void 0,De),stencilBuffer:_.stencil,colorSpace:e.outputColorSpace,samples:_.antialias?4:0,resolveDepthBuffer:u.ignoreDepthValues===!1,resolveStencilBuffer:u.ignoreDepthValues===!1,storeMultisampledDepthBuffer:u.ignoreDepthValues===!1,storeMultisampledStencilBuffer:u.ignoreDepthValues===!1})}else{let De={antialias:_.antialias,alpha:!0,depth:_.depth,stencil:_.stencil,framebufferScaleFactor:r};f=new XRWebGLLayer(s,t,De),s.updateRenderState({baseLayer:f}),e.setPixelRatio(1),e.setSize(f.framebufferWidth,f.framebufferHeight,!1),y=new sn(f.framebufferWidth,f.framebufferHeight,{format:Nn,type:zn,colorSpace:e.outputColorSpace,stencilBuffer:_.stencil,resolveDepthBuffer:f.ignoreDepthValues===!1,resolveStencilBuffer:f.ignoreDepthValues===!1,storeMultisampledDepthBuffer:f.ignoreDepthValues===!1,storeMultisampledStencilBuffer:f.ignoreDepthValues===!1})}y.isXRRenderTarget=!0,this.setFoveation(l),c=null,o=await s.requestReferenceSpace(a),Ge.setContext(s),Ge.start(),i.isPresenting=!0,i.dispatchEvent({type:"sessionstart"})}},this.getEnvironmentBlendMode=function(){if(s!==null)return s.environmentBlendMode},this.getDepthTexture=function(){return g.getDepthTexture()};function re(Q){for(let we=0;we<Q.removed.length;we++){let De=Q.removed[we],Ie=w.indexOf(De);Ie>=0&&(w[Ie]=null,A[Ie].disconnect(De))}for(let we=0;we<Q.added.length;we++){let De=Q.added[we],Ie=w.indexOf(De);if(Ie===-1){for(let We=0;We<A.length;We++)if(We>=w.length){w.push(De),Ie=We;break}else if(w[We]===null){w[We]=De,Ie=We;break}if(Ie===-1)break}let ge=A[Ie];ge&&ge.connect(De)}}function Z(Q,we){we===null?Q.matrixWorld.copy(Q.matrix):Q.matrixWorld.multiplyMatrices(we.matrixWorld,Q.matrix),Q.matrixWorldInverse.copy(Q.matrixWorld).invert()}this.updateCamera=function(Q){if(s===null)return;let we=Q.near,De=Q.far;g.texture!==null&&(g.depthNear>0&&(we=g.depthNear),g.depthFar>0&&(De=g.depthFar)),W.near=U.near=P.near=we,W.far=U.far=P.far=De,(I!==W.near||X!==W.far)&&(s.updateRenderState({depthNear:W.near,depthFar:W.far}),I=W.near,X=W.far),W.layers.mask=Q.layers.mask|6,P.layers.mask=W.layers.mask&-5,U.layers.mask=W.layers.mask&-3;let Ie=Q.parent,ge=W.cameras;Z(W,Ie);for(let We=0;We<ge.length;We++)Z(ge[We],Ie);W.projectionMatrix.copy(P.projectionMatrix),W.projectionMatrixInverse.copy(P.projectionMatrixInverse),L===null&&Q.isPerspectiveCamera&&(L={camera:Q,fov:Q.fov,zoom:Q.zoom}),ne(Q,W,Ie)};function ne(Q,we,De){De===null?Q.matrix.copy(we.matrixWorld):(Q.matrix.copy(De.matrixWorld),Q.matrix.invert(),Q.matrix.multiply(we.matrixWorld)),Q.matrix.decompose(Q.position,Q.quaternion,Q.scale),Q.updateMatrixWorld(!0),Q.projectionMatrix.copy(we.projectionMatrix),Q.projectionMatrixInverse.copy(we.projectionMatrixInverse),Q.isPerspectiveCamera&&(Q.fov=go*2*Math.atan(1/Q.projectionMatrix.elements[5]),Q.zoom=1)}this.getCamera=function(){return W},this.getFoveation=function(){if(!(u===null&&f===null))return l},this.setFoveation=function(Q){l=Q,u!==null&&(u.fixedFoveation=Q),f!==null&&f.fixedFoveation!==void 0&&(f.fixedFoveation=Q)},this.hasDepthSensing=function(){return g.texture!==null},this.getDepthSensingMesh=function(){return g.getMesh(W)},this.getCameraTexture=function(Q){return m[Q]};let oe=null;function Le(Q,we){if(h=we.getViewerPose(c||o),p=we,h!==null){let De=h.views;f!==null&&(e.setRenderTargetFramebuffer(y,f.framebuffer),e.setRenderTarget(y));let Ie=!1;De.length!==W.cameras.length&&(W.cameras.length=0,Ie=!0);for(let Ve=0;Ve<De.length;Ve++){let at=De[Ve],gt=null;if(f!==null)gt=f.getViewport(at);else{let en=d.getViewSubImage(u,at);gt=en.viewport,Ve===0&&(e.setRenderTargetTextures(y,en.colorTexture,en.depthStencilTexture),e.setRenderTarget(y))}let nt=k[Ve];nt===void 0&&(nt=new St,nt.layers.enable(Ve),nt.viewport=new ct,k[Ve]=nt),nt.matrix.fromArray(at.transform.matrix),nt.matrix.decompose(nt.position,nt.quaternion,nt.scale),nt.projectionMatrix.fromArray(at.projectionMatrix),nt.projectionMatrixInverse.copy(nt.projectionMatrix).invert(),nt.viewport.set(gt.x,gt.y,gt.width,gt.height),Ve===0&&(W.matrix.copy(nt.matrix),W.matrix.decompose(W.position,W.quaternion,W.scale)),Ie===!0&&W.cameras.push(nt)}let ge=s.enabledFeatures;if(ge&&ge.includes("depth-sensing")&&s.depthUsage=="gpu-optimized"&&v){d=i.getBinding();let Ve=d.getDepthInformation(De[0]);Ve&&Ve.isValid&&Ve.texture&&g.init(Ve,s.renderState)}if(ge&&ge.includes("camera-access")&&v){e.state.unbindTexture(),d=i.getBinding();for(let Ve=0;Ve<De.length;Ve++){let at=De[Ve].camera;if(at){let gt=m[at];gt||(gt=new wo,m[at]=gt);let nt=d.getCameraImage(at);gt.sourceTexture=nt}}}}for(let De=0;De<A.length;De++){let Ie=w[De],ge=A[De];Ie!==null&&ge!==void 0&&ge.update(Ie,we,c||o)}oe&&oe(Q,we),we.detectedPlanes&&i.dispatchEvent({type:"planesdetected",data:we}),p=null}let Ge=new pp;Ge.setAnimationLoop(Le),this.setAnimationLoop=function(Q){oe=Q},this.dispose=function(){}}},Hy=new Ce,Ep=new Ye;Ep.set(-1,0,0,0,1,0,0,0,1);function Vy(n,e){function t(g,m){g.matrixAutoUpdate===!0&&g.updateMatrix(),m.value.copy(g.matrix)}function i(g,m){m.color.getRGB(g.fogColor.value,tu(n)),m.isFog?(g.fogNear.value=m.near,g.fogFar.value=m.far):m.isFogExp2&&(g.fogDensity.value=m.density)}function s(g,m,_,T,y){m.isNodeMaterial?m.uniformsNeedUpdate=!1:m.isMeshBasicMaterial?r(g,m):m.isMeshLambertMaterial?(r(g,m),m.envMap&&(g.envMapIntensity.value=m.envMapIntensity)):m.isMeshToonMaterial?(r(g,m),d(g,m)):m.isMeshPhongMaterial?(r(g,m),h(g,m),m.envMap&&(g.envMapIntensity.value=m.envMapIntensity)):m.isMeshStandardMaterial?(r(g,m),u(g,m),m.isMeshPhysicalMaterial&&f(g,m,y)):m.isMeshMatcapMaterial?(r(g,m),p(g,m)):m.isMeshDepthMaterial?r(g,m):m.isMeshDistanceMaterial?(r(g,m),v(g,m)):m.isMeshNormalMaterial?r(g,m):m.isLineBasicMaterial?(o(g,m),m.isLineDashedMaterial&&a(g,m)):m.isPointsMaterial?l(g,m,_,T):m.isSpriteMaterial?c(g,m):m.isShadowMaterial?(g.color.value.copy(m.color),g.opacity.value=m.opacity):m.isShaderMaterial&&(m.uniformsNeedUpdate=!1)}function r(g,m){g.opacity.value=m.opacity,m.color&&g.diffuse.value.copy(m.color),m.emissive&&g.emissive.value.copy(m.emissive).multiplyScalar(m.emissiveIntensity),m.map&&(g.map.value=m.map,t(m.map,g.mapTransform)),m.alphaMap&&(g.alphaMap.value=m.alphaMap,t(m.alphaMap,g.alphaMapTransform)),m.bumpMap&&(g.bumpMap.value=m.bumpMap,t(m.bumpMap,g.bumpMapTransform),g.bumpScale.value=m.bumpScale,m.side===Wt&&(g.bumpScale.value*=-1)),m.normalMap&&(g.normalMap.value=m.normalMap,t(m.normalMap,g.normalMapTransform),g.normalScale.value.copy(m.normalScale),m.side===Wt&&g.normalScale.value.negate()),m.displacementMap&&(g.displacementMap.value=m.displacementMap,t(m.displacementMap,g.displacementMapTransform),g.displacementScale.value=m.displacementScale,g.displacementBias.value=m.displacementBias),m.emissiveMap&&(g.emissiveMap.value=m.emissiveMap,t(m.emissiveMap,g.emissiveMapTransform)),m.specularMap&&(g.specularMap.value=m.specularMap,t(m.specularMap,g.specularMapTransform)),m.alphaTest>0&&(g.alphaTest.value=m.alphaTest);let _=e.get(m),T=_.envMap,y=_.envMapRotation;T&&(g.envMap.value=T,g.envMapRotation.value.setFromMatrix4(Hy.makeRotationFromEuler(y)).transpose(),T.isCubeTexture&&T.isRenderTargetTexture===!1&&g.envMapRotation.value.premultiply(Ep),g.reflectivity.value=m.reflectivity,g.ior.value=m.ior,g.refractionRatio.value=m.refractionRatio),m.lightMap&&(g.lightMap.value=m.lightMap,g.lightMapIntensity.value=m.lightMapIntensity,t(m.lightMap,g.lightMapTransform)),m.aoMap&&(g.aoMap.value=m.aoMap,g.aoMapIntensity.value=m.aoMapIntensity,t(m.aoMap,g.aoMapTransform))}function o(g,m){g.diffuse.value.copy(m.color),g.opacity.value=m.opacity,m.map&&(g.map.value=m.map,t(m.map,g.mapTransform))}function a(g,m){g.dashSize.value=m.dashSize,g.totalSize.value=m.dashSize+m.gapSize,g.scale.value=m.scale}function l(g,m,_,T){g.diffuse.value.copy(m.color),g.opacity.value=m.opacity,g.size.value=m.size*_,g.scale.value=T*.5,m.map&&(g.map.value=m.map,t(m.map,g.uvTransform)),m.alphaMap&&(g.alphaMap.value=m.alphaMap,t(m.alphaMap,g.alphaMapTransform)),m.alphaTest>0&&(g.alphaTest.value=m.alphaTest)}function c(g,m){g.diffuse.value.copy(m.color),g.opacity.value=m.opacity,g.rotation.value=m.rotation,m.map&&(g.map.value=m.map,t(m.map,g.mapTransform)),m.alphaMap&&(g.alphaMap.value=m.alphaMap,t(m.alphaMap,g.alphaMapTransform)),m.alphaTest>0&&(g.alphaTest.value=m.alphaTest)}function h(g,m){g.specular.value.copy(m.specular),g.shininess.value=Math.max(m.shininess,1e-4)}function d(g,m){m.gradientMap&&(g.gradientMap.value=m.gradientMap)}function u(g,m){g.metalness.value=m.metalness,m.metalnessMap&&(g.metalnessMap.value=m.metalnessMap,t(m.metalnessMap,g.metalnessMapTransform)),g.roughness.value=m.roughness,m.roughnessMap&&(g.roughnessMap.value=m.roughnessMap,t(m.roughnessMap,g.roughnessMapTransform)),m.envMap&&(g.envMapIntensity.value=m.envMapIntensity)}function f(g,m,_){g.ior.value=m.ior,m.diffuseRoughness>0&&(g.diffuseRoughness.value=m.diffuseRoughness,m.diffuseRoughnessMap&&(g.diffuseRoughnessMap.value=m.diffuseRoughnessMap,t(m.diffuseRoughnessMap,g.diffuseRoughnessMapTransform))),m.sheen>0&&(g.sheenColor.value.copy(m.sheenColor).multiplyScalar(m.sheen),g.sheenRoughness.value=m.sheenRoughness,m.sheenColorMap&&(g.sheenColorMap.value=m.sheenColorMap,t(m.sheenColorMap,g.sheenColorMapTransform)),m.sheenRoughnessMap&&(g.sheenRoughnessMap.value=m.sheenRoughnessMap,t(m.sheenRoughnessMap,g.sheenRoughnessMapTransform))),m.clearcoat>0&&(g.clearcoat.value=m.clearcoat,g.clearcoatRoughness.value=m.clearcoatRoughness,m.clearcoatMap&&(g.clearcoatMap.value=m.clearcoatMap,t(m.clearcoatMap,g.clearcoatMapTransform)),m.clearcoatRoughnessMap&&(g.clearcoatRoughnessMap.value=m.clearcoatRoughnessMap,t(m.clearcoatRoughnessMap,g.clearcoatRoughnessMapTransform)),m.clearcoatNormalMap&&(g.clearcoatNormalMap.value=m.clearcoatNormalMap,t(m.clearcoatNormalMap,g.clearcoatNormalMapTransform),g.clearcoatNormalScale.value.copy(m.clearcoatNormalScale),m.side===Wt&&g.clearcoatNormalScale.value.negate())),m.dispersion>0&&(g.dispersion.value=m.dispersion),m.retroreflectivity>0&&(g.retroreflectivity.value=m.retroreflectivity),m.iridescence>0&&(g.iridescence.value=m.iridescence,g.iridescenceIOR.value=m.iridescenceIOR,g.iridescenceThicknessMinimum.value=m.iridescenceThicknessMinimum,g.iridescenceThicknessMaximum.value=m.iridescenceThicknessMaximum,m.iridescenceMap&&(g.iridescenceMap.value=m.iridescenceMap,t(m.iridescenceMap,g.iridescenceMapTransform)),m.iridescenceThicknessMap&&(g.iridescenceThicknessMap.value=m.iridescenceThicknessMap,t(m.iridescenceThicknessMap,g.iridescenceThicknessMapTransform))),m.transmission>0&&(g.transmission.value=m.transmission,g.transmissionSamplerMap.value=_.texture,g.transmissionSamplerSize.value.set(_.width,_.height),m.transmissionMap&&(g.transmissionMap.value=m.transmissionMap,t(m.transmissionMap,g.transmissionMapTransform)),g.thickness.value=m.thickness,m.thicknessMap&&(g.thicknessMap.value=m.thicknessMap,t(m.thicknessMap,g.thicknessMapTransform)),g.attenuationDistance.value=m.attenuationDistance,g.attenuationColor.value.copy(m.attenuationColor)),m.anisotropy>0&&(g.anisotropyVector.value.set(m.anisotropy*Math.cos(m.anisotropyRotation),m.anisotropy*Math.sin(m.anisotropyRotation)),m.anisotropyMap&&(g.anisotropyMap.value=m.anisotropyMap,t(m.anisotropyMap,g.anisotropyMapTransform))),g.specularIntensity.value=m.specularIntensity,g.specularColor.value.copy(m.specularColor),m.specularColorMap&&(g.specularColorMap.value=m.specularColorMap,t(m.specularColorMap,g.specularColorMapTransform)),m.specularIntensityMap&&(g.specularIntensityMap.value=m.specularIntensityMap,t(m.specularIntensityMap,g.specularIntensityMapTransform))}function p(g,m){m.matcap&&(g.matcap.value=m.matcap)}function v(g,m){let _=e.get(m).light;g.referencePosition.value.setFromMatrixPosition(_.matrixWorld),g.nearDistance.value=_.shadow.camera.near,g.farDistance.value=_.shadow.camera.far}return{refreshFogUniforms:i,refreshMaterialUniforms:s}}function Gy(n,e,t,i){let s={},r={};function o(_,T){let y=T.program;i.uniformBlockBinding(_,y,s[_.id])}function a(_,T){let y=s[_.id];y===void 0&&(p(_),y=l(_),s[_.id]=y,_.addEventListener("dispose",g));let A=T.program;i.updateUBOMapping(_,A);let w=e.render.frame;r[_.id]!==w&&(c(_),r[_.id]=w)}function l(_){let T=n.createBuffer(),y=_.__size,A=_.usage;return n.bindBuffer(n.UNIFORM_BUFFER,T),n.bufferData(n.UNIFORM_BUFFER,y,A),n.bindBuffer(n.UNIFORM_BUFFER,null),T}function c(_){let T=s[_.id],y=_.uniforms,A=_.__cache;n.bindBuffer(n.UNIFORM_BUFFER,T);for(let w=0,x=y.length;w<x;w++){let b=y[w];if(Array.isArray(b))for(let L=0,P=b.length;L<P;L++)h(b[L],w,L,A);else h(b,w,0,A)}n.bindBuffer(n.UNIFORM_BUFFER,null)}function h(_,T,y,A){if(u(_,T,y,A)===!0){let w=_.__offset,x=_.value;if(Array.isArray(x)){let b=0;for(let L=0;L<x.length;L++){let P=x[L],U=v(P,!0);d(P,_.__data,b),b+=U.storage/Float32Array.BYTES_PER_ELEMENT}}else d(x,_.__data,0);n.bufferSubData(n.UNIFORM_BUFFER,w,_.__data)}}function d(_,T,y){typeof _=="number"||typeof _=="boolean"?T[y]=_:_.isMatrix3?(T[y]=_.elements[0],T[y+1]=_.elements[1],T[y+2]=_.elements[2],T[y+3]=0,T[y+4]=_.elements[3],T[y+5]=_.elements[4],T[y+6]=_.elements[5],T[y+7]=0,T[y+8]=_.elements[6],T[y+9]=_.elements[7],T[y+10]=_.elements[8],T[y+11]=0):ArrayBuffer.isView(_)?T.set(_.subarray(0,T.length-y),y):_.toArray(T,y)}function u(_,T,y,A){let w=_.value,x=T+"_"+y;if(Array.isArray(w)){A[x]===void 0&&(A[x]=[]);let b=A[x],L=!1;for(let P=0;P<w.length;P++)f(w[P],b,P)===!0&&(L=!0);return L}return f(w,A,x)}function f(_,T,y){if(T[y]===void 0)return typeof _=="number"||typeof _=="boolean"?T[y]=_:ArrayBuffer.isView(_)?T[y]=_.slice():T[y]=_.clone(),!0;{let A=T[y];if(typeof _=="number"||typeof _=="boolean"){if(A!==_)return T[y]=_,!0}else{if(ArrayBuffer.isView(_))return!0;if(A.equals(_)===!1)return A.copy(_),!0}}return!1}function p(_){let T=_.uniforms,y=0,A=16;for(let x=0,b=T.length;x<b;x++){let L=Array.isArray(T[x])?T[x]:[T[x]];for(let P=0,U=L.length;P<U;P++){let k=L[P],W=Array.isArray(k.value)?k.value:[k.value],I=Array.isArray(T[x])||Array.isArray(k.value),X=y;for(let q=0,re=W.length;q<re;q++){let Z=W[q],ne=v(Z,I),oe=y%A,Le=oe%ne.boundary,Ge=oe+Le;y+=Le,Ge!==0&&A-Ge<ne.storage&&(y+=A-Ge),q===0&&(X=y),y+=ne.storage}let J=k.type==="int"?Int32Array:k.type==="uint"?Uint32Array:Float32Array;k.__data=new J((y-X)/Float32Array.BYTES_PER_ELEMENT),k.__offset=X}}let w=y%A;return w>0&&(y+=A-w),_.__size=y,_.__cache={},this}function v(_,T){let y={boundary:0,storage:0};return typeof _=="number"||typeof _=="boolean"?(y.boundary=4,y.storage=4):_.isVector2?(y.boundary=8,y.storage=8):_.isVector3||_.isColor?(y.boundary=16,y.storage=12):_.isVector4?(y.boundary=16,y.storage=16):_.isMatrix3?(y.boundary=16,y.storage=48):_.isMatrix4?(y.boundary=16,y.storage=64):_.isTexture?qe("WebGLRenderer: Texture samplers can not be part of an uniforms group."):ArrayBuffer.isView(_)?(y.boundary=16,y.storage=_.byteLength):qe("WebGLRenderer: Unsupported uniform value type.",_),T===!0&&(y.boundary=16,y.storage=Math.ceil(y.storage/16)*16),y}function g(_){let T=_.target;T.removeEventListener("dispose",g),n.deleteBuffer(s[T.id]),delete s[T.id],delete r[T.id]}function m(){for(let _ in s)n.deleteBuffer(s[_]);s={},r={}}return{bind:o,update:a,dispose:m}}var Wy=new Uint16Array([12469,15057,12620,14925,13266,14620,13807,14376,14323,13990,14545,13625,14713,13328,14840,12882,14931,12528,14996,12233,15039,11829,15066,11525,15080,11295,15085,10976,15082,10705,15073,10495,13880,14564,13898,14542,13977,14430,14158,14124,14393,13732,14556,13410,14702,12996,14814,12596,14891,12291,14937,11834,14957,11489,14958,11194,14943,10803,14921,10506,14893,10278,14858,9960,14484,14039,14487,14025,14499,13941,14524,13740,14574,13468,14654,13106,14743,12678,14818,12344,14867,11893,14889,11509,14893,11180,14881,10751,14852,10428,14812,10128,14765,9754,14712,9466,14764,13480,14764,13475,14766,13440,14766,13347,14769,13070,14786,12713,14816,12387,14844,11957,14860,11549,14868,11215,14855,10751,14825,10403,14782,10044,14729,9651,14666,9352,14599,9029,14967,12835,14966,12831,14963,12804,14954,12723,14936,12564,14917,12347,14900,11958,14886,11569,14878,11247,14859,10765,14828,10401,14784,10011,14727,9600,14660,9289,14586,8893,14508,8533,15111,12234,15110,12234,15104,12216,15092,12156,15067,12010,15028,11776,14981,11500,14942,11205,14902,10752,14861,10393,14812,9991,14752,9570,14682,9252,14603,8808,14519,8445,14431,8145,15209,11449,15208,11451,15202,11451,15190,11438,15163,11384,15117,11274,15055,10979,14994,10648,14932,10343,14871,9936,14803,9532,14729,9218,14645,8742,14556,8381,14461,8020,14365,7603,15273,10603,15272,10607,15267,10619,15256,10631,15231,10614,15182,10535,15118,10389,15042,10167,14963,9787,14883,9447,14800,9115,14710,8665,14615,8318,14514,7911,14411,7507,14279,7198,15314,9675,15313,9683,15309,9712,15298,9759,15277,9797,15229,9773,15166,9668,15084,9487,14995,9274,14898,8910,14800,8539,14697,8234,14590,7790,14479,7409,14367,7067,14178,6621,15337,8619,15337,8631,15333,8677,15325,8769,15305,8871,15264,8940,15202,8909,15119,8775,15022,8565,14916,8328,14804,8009,14688,7614,14569,7287,14448,6888,14321,6483,14088,6171,15350,7402,15350,7419,15347,7480,15340,7613,15322,7804,15287,7973,15229,8057,15148,8012,15046,7846,14933,7611,14810,7357,14682,7069,14552,6656,14421,6316,14251,5948,14007,5528,15356,5942,15356,5977,15353,6119,15348,6294,15332,6551,15302,6824,15249,7044,15171,7122,15070,7050,14949,6861,14818,6611,14679,6349,14538,6067,14398,5651,14189,5311,13935,4958,15359,4123,15359,4153,15356,4296,15353,4646,15338,5160,15311,5508,15263,5829,15188,6042,15088,6094,14966,6001,14826,5796,14678,5543,14527,5287,14377,4985,14133,4586,13869,4257,15360,1563,15360,1642,15358,2076,15354,2636,15341,3350,15317,4019,15273,4429,15203,4732,15105,4911,14981,4932,14836,4818,14679,4621,14517,4386,14359,4156,14083,3795,13808,3437,15360,122,15360,137,15358,285,15355,636,15344,1274,15322,2177,15281,2765,15215,3223,15120,3451,14995,3569,14846,3567,14681,3466,14511,3305,14344,3121,14037,2800,13753,2467,15360,0,15360,1,15359,21,15355,89,15346,253,15325,479,15287,796,15225,1148,15133,1492,15008,1749,14856,1882,14685,1886,14506,1783,14324,1608,13996,1398,13702,1183]),Pi=null;function Xy(){return Pi===null&&(Pi=new Gi(Wy,16,16,_s,Qt),Pi.name="DFG_LUT",Pi.minFilter=Xt,Pi.magFilter=Xt,Pi.wrapS=Si,Pi.wrapT=Si,Pi.generateMipmaps=!1,Pi.needsUpdate=!0),Pi}var pc=class{constructor(e={}){let{canvas:t=kf(),context:i=null,depth:s=!0,stencil:r=!1,alpha:o=!1,antialias:a=!1,premultipliedAlpha:l=!0,preserveDrawingBuffer:c=!1,powerPreference:h="default",failIfMajorPerformanceCaveat:d=!1,reversedDepthBuffer:u=!1,outputBufferType:f=zn}=e;this.isWebGLRenderer=!0;let p;if(i!==null){if(typeof WebGLRenderingContext<"u"&&i instanceof WebGLRenderingContext)throw new Error("THREE.WebGLRenderer: WebGL 1 is not supported since r163.");p=i.getContextAttributes().alpha}else p=o;let v=f,g=new Set([Dl,Nl,Ll]),m=new Set([zn,xi,Dr,er,Cl,Pl]),_=new Uint32Array(4),T=new Int32Array(4),y={textures:[],min:[],max:[],resolution:[]},A=null,w=null,x=[],b=[],L=null;this.domElement=t,this.debug={checkShaderErrors:!0,diagnostics:{keywords:!1},onShaderError:null},this.autoClear=!0,this.autoClearColor=!0,this.autoClearDepth=!0,this.autoClearStencil=!0,this.sortObjects=!0,this.clippingPlanes=[],this.localClippingEnabled=!1,this.toneMapping=jn,this.toneMappingExposure=1,this.transmissionResolutionScale=1;let P=this,U=!1,k=null,W=null,I=null,X=null;this._outputColorSpace=Vt;let J=0,q=0,re=null,Z=-1,ne=null,oe=new ct,Le=new ct,Ge=null,Q=new Ne(0),we=0,De=t.width,Ie=t.height,ge=1,We=null,Rt=null,Ve=new ct(0,0,De,Ie),at=new ct(0,0,De,Ie),gt=!1,nt=new us,en=new tl,tn=!1,kn=!1,zt=new Ce,Mi=new M,an=new ct,ni={background:null,fog:null,environment:null,overrideMaterial:null,isScene:!0},ii=!1;function si(){return re===null?ge:1}let z=i;function ri(E,F){return t.getContext(E,F)}let Ot,Bt,Te,nn,Je,et,C,S,V,he,se,xe,Se,ee,te,_e,N,ie,j,ye,pe,ve,He;try{let E={alpha:!0,depth:s,stencil:r,antialias:a,premultipliedAlpha:l,preserveDrawingBuffer:c,powerPreference:h,failIfMajorPerformanceCaveat:d};if("setAttribute"in t&&t.setAttribute("data-engine",`three.js r${"187"}`),t.addEventListener("webglcontextlost",Xe,!1),t.addEventListener("webglcontextrestored",it,!1),t.addEventListener("webglcontextcreationerror",Ae,!1),z===null){let F="webgl2";if(z=ri(F,E),z===null)throw ri(F)?new Error("THREE.WebGLRenderer: Error creating WebGL context with your selected attributes."):new Error("THREE.WebGLRenderer: Error creating WebGL context.")}rt()}catch(E){throw t.removeEventListener("webglcontextlost",Xe,!1),t.removeEventListener("webglcontextrestored",it,!1),t.removeEventListener("webglcontextcreationerror",Ae,!1),je("WebGLRenderer: "+E.message),E}function rt(){Ot=new n_(z),Ot.init(),pe=new By(z,Ot),Bt=new Xv(z,Ot,e,pe),Te=new Uy(z,Ot),Bt.reversedDepthBuffer&&u&&Te.buffers.depth.setReversed(!0),W=z.createFramebuffer(),I=z.createFramebuffer(),X=z.createFramebuffer(),nn=new r_(z),Je=new by,et=new Oy(z,Ot,Te,Je,Bt,pe,nn),C=new t_(P),S=new ag(z),ve=new Gv(z,S),V=new i_(z,S,nn,ve),he=new a_(z,V,S,ve,nn),ie=new o_(z,Bt,et),te=new qv(Je),se=new My(P,C,Ot,Bt,ve,te),xe=new Vy(P,Je),Se=new Ey,ee=new Py(Ot),N=new Vv(P,C,Te,he,p,l),_e=new Fy(P,he,Bt),He=new Gy(z,nn,Bt,Te),j=new Wv(z,Ot,nn),ye=new s_(z,Ot,nn),nn.programs=se.programs,P.capabilities=Bt,P.extensions=Ot,P.properties=Je,P.renderLists=Se,P.shadowMap=_e,P.state=Te,P.info=nn}v!==zn&&(L=new c_(v,t.width,t.height,a,s,r));let ue=new pu(P,z);this.xr=ue,this.getContext=function(){return z},this.getContextAttributes=function(){return z.getContextAttributes()},this.forceContextLoss=function(){let E=Ot.get("WEBGL_lose_context");E&&E.loseContext()},this.forceContextRestore=function(){let E=Ot.get("WEBGL_lose_context");E&&E.restoreContext()},this.getPixelRatio=function(){return ge},this.setPixelRatio=function(E){E!==void 0&&(ge=E,this.setSize(De,Ie,!1))},this.getSize=function(E){return E.set(De,Ie)},this.setSize=function(E,F,$=!0){if(ue.isPresenting){qe("WebGLRenderer: Can't change size while VR device is presenting.");return}De=E,Ie=F,t.width=Math.floor(E*ge),t.height=Math.floor(F*ge),$===!0&&(t.style.width=E+"px",t.style.height=F+"px"),L!==null&&L.setSize(t.width,t.height),this.setViewport(0,0,E,F)},this.getDrawingBufferSize=function(E){return E.set(De*ge,Ie*ge).floor()},this.setDrawingBufferSize=function(E,F,$){De=E,Ie=F,ge=$,t.width=Math.floor(E*$),t.height=Math.floor(F*$),this.setViewport(0,0,E,F)},this.setEffects=function(E){if(v===zn){je("WebGLRenderer: setEffects() requires outputBufferType set to HalfFloatType or FloatType.");return}if(E){for(let F=0;F<E.length;F++)if(E[F].isOutputPass===!0){qe("WebGLRenderer: OutputPass is not needed in setEffects(). Tone mapping and color space conversion are applied automatically.");break}}L.setEffects(E||[])},this.getCurrentViewport=function(E){return E.copy(oe)},this.getViewport=function(E){return E.copy(Ve)},this.setViewport=function(E,F,$,H){E.isVector4?Ve.set(E.x,E.y,E.z,E.w):Ve.set(E,F,$,H),Te.viewport(oe.copy(Ve).multiplyScalar(si()).round())},this.getScissor=function(E){return E.copy(at)},this.setScissor=function(E,F,$,H){E.isVector4?at.set(E.x,E.y,E.z,E.w):at.set(E,F,$,H),Te.scissor(Le.copy(at).multiplyScalar(si()).round())},this.getScissorTest=function(){return gt},this.setScissorTest=function(E){Te.setScissorTest(gt=E)},this.setOpaqueSort=function(E){We=E},this.setTransparentSort=function(E){Rt=E},this.getClearColor=function(E){return E.copy(N.getClearColor())},this.setClearColor=function(){N.setClearColor(...arguments)},this.getClearAlpha=function(){return N.getClearAlpha()},this.setClearAlpha=function(){N.setClearAlpha(...arguments)},this.clear=function(E=!0,F=!0,$=!0){let H=0;if(E){let G=!1;if(re!==null){let Ee=re.texture.format;G=g.has(Ee)}if(G){let Ee=re.texture.type,Ue=m.has(Ee),be=N.getClearColor(),Pe=N.getClearAlpha(),ke=be.r,tt=be.g,ft=be.b;Ue?(_[0]=ke,_[1]=tt,_[2]=ft,_[3]=Pe,z.clearBufferuiv(z.COLOR,0,_)):(T[0]=ke,T[1]=tt,T[2]=ft,T[3]=Pe,z.clearBufferiv(z.COLOR,0,T))}else H|=z.COLOR_BUFFER_BIT}F&&(H|=z.DEPTH_BUFFER_BIT,this.state.buffers.depth.setMask(!0)),$&&(H|=z.STENCIL_BUFFER_BIT,this.state.buffers.stencil.setMask(4294967295)),H!==0&&z.clear(H)},this.clearColor=function(){this.clear(!0,!1,!1)},this.clearDepth=function(){this.clear(!1,!0,!1)},this.clearStencil=function(){this.clear(!1,!1,!0)},this.setNodesHandler=function(E){E.setRenderer(this),k=E},this.dispose=function(){t.removeEventListener("webglcontextlost",Xe,!1),t.removeEventListener("webglcontextrestored",it,!1),t.removeEventListener("webglcontextcreationerror",Ae,!1),N.dispose(),Se.dispose(),ee.dispose(),et.dispose(),Je.dispose(),C.dispose(),he.dispose(),V.dispose(),ve.dispose(),He.dispose(),se.dispose(),ue.dispose(),ue.removeEventListener("sessionstart",dd),ue.removeEventListener("sessionend",fd),Ds.stop()};function Xe(E){E.preventDefault(),Kh("WebGLRenderer: Context Lost."),U=!0}function it(){Kh("WebGLRenderer: Context Restored."),U=!1;let E=nn.autoReset,F=_e.enabled,$=_e.autoUpdate,H=_e.needsUpdate,G=_e.type;rt(),nn.autoReset=E,_e.enabled=F,_e.autoUpdate=$,_e.needsUpdate=H,_e.type=G}function Ae(E){je("WebGLRenderer: A WebGL context could not be created. Reason: ",E.statusMessage)}function Mt(E){let F=E.target;F.removeEventListener("dispose",Mt),ln(F)}function ln(E){is(E),Je.remove(E)}function is(E){let F=Je.get(E).programs;F!==void 0&&(F.forEach(function($){se.releaseProgram($)}),E.isShaderMaterial&&se.releaseShaderCache(E))}this.renderBufferDirect=function(E,F,$,H,G,Ee){F===null&&(F=ni);let Ue=G.isMesh&&G.matrixWorld.determinantAffine()<0,be=c0(E,F,$,H,G);Te.setMaterial(H,Ue);let Pe=$.index,ke=1;if(H.wireframe===!0){if(Pe=V.getWireframeAttribute($),Pe===void 0)return;ke=2}let tt=$.drawRange,ft=$.attributes.position,Oe=tt.start*ke,pt=(tt.start+tt.count)*ke;Ee!==null&&(Oe=Math.max(Oe,Ee.start*ke),pt=Math.min(pt,(Ee.start+Ee.count)*ke)),Pe!==null?(Oe=Math.max(Oe,0),pt=Math.min(pt,Pe.count)):ft!=null&&(Oe=Math.max(Oe,0),pt=Math.min(pt,ft.count));let $t=pt-Oe;if($t<0||$t===1/0)return;ve.setup(G,H,be,$,Pe);let Ct,At=j;if(Pe!==null&&(Ct=S.get(Pe),At=ye,At.setIndex(Ct)),G.isMesh)H.wireframe===!0?(Te.setLineWidth(H.wireframeLinewidth*si()),At.setMode(z.LINES)):At.setMode(z.TRIANGLES);else if(G.isLine){let _n=H.linewidth;_n===void 0&&(_n=1),Te.setLineWidth(_n*si()),G.isLineSegments?At.setMode(z.LINES):G.isLineLoop?At.setMode(z.LINE_LOOP):At.setMode(z.LINE_STRIP)}else G.isPoints?At.setMode(z.POINTS):G.isSprite&&At.setMode(z.TRIANGLES);if(G.isBatchedMesh)if(Ot.get("WEBGL_multi_draw"))At.renderMultiDraw(G._multiDrawStarts,G._multiDrawCounts,G._multiDrawCount);else{let _n=G._multiDrawStarts,Be=G._multiDrawCounts,In=G._multiDrawCount,yt=Pe?S.get(Pe).bytesPerElement:1,Fs=Je.get(H).currentProgram.getUniforms();for(let yn=0;yn<In;yn++)Fs.setValue(z,"_gl_DrawID",yn),At.render(_n[yn]/yt,Be[yn])}else if(G.isInstancedMesh)At.renderInstances(Oe,$t,G.count);else if($.isInstancedBufferGeometry){let _n=$._maxInstanceCount!==void 0?$._maxInstanceCount:1/0,Be=Math.min($.instanceCount,_n);At.renderInstances(Oe,$t,Be)}else At.render(Oe,$t)};function ud(E,F,$,H){k!==null&&E.isNodeMaterial&&k.setObject(H,E),tn===!0&&te.setState(E,$,!1),E.transparent===!0&&E.side===wn&&E.forceSinglePass===!1?(E.side=Wt,E.needsUpdate=!0,to(E,F,H),E.side=xs,E.needsUpdate=!0,to(E,F,H),E.side=wn):to(E,F,H)}this.compile=function(E,F,$=null){$===null&&($=E),k!==null&&k.renderStart(E,F,$),w=ee.get($),w.init(F),b.push(w),$.traverseVisible(function(G){G.isLight&&G.layers.test(F.layers)&&(w.pushLight(G),G.castShadow&&w.pushShadow(G))}),E!==$&&E.traverseVisible(function(G){G.isLight&&G.layers.test(F.layers)&&(w.pushLight(G),G.castShadow&&w.pushShadow(G))}),w.setupLights(),k!==null&&k.updateLights(w.state.lightsArray),kn=this.localClippingEnabled,tn=te.init(this.clippingPlanes,kn),tn===!0&&te.setGlobalState(this.clippingPlanes,F),k!==null&&_e.render(w.state.shadowsArray,$,F);let H=new Set;return E.traverse(function(G){if(!(G.isMesh||G.isPoints||G.isLine||G.isSprite))return;let Ee=G.material;if(Ee)if(Array.isArray(Ee))for(let Ue=0;Ue<Ee.length;Ue++){let be=Ee[Ue];ud(be,$,F,G),H.add(be)}else ud(Ee,$,F,G),H.add(Ee)}),w=b.pop(),k!==null&&k.renderEnd(),H},this.compileAsync=function(E,F,$=null){let H=this.compile(E,F,$);return new Promise(G=>{function Ee(){if(H.forEach(function(Ue){let Pe=Je.get(Ue).currentProgram;(Pe===void 0||Pe.isReady())&&H.delete(Ue)}),H.size===0){G(E);return}setTimeout(Ee,10)}Ot.get("KHR_parallel_shader_compile")!==null?Ee():setTimeout(Ee,10)})};let $c=null;function a0(E){$c&&$c(E)}function dd(){Ds.stop()}function fd(){Ds.start()}let Ds=new pp;Ds.setAnimationLoop(a0),typeof self<"u"&&Ds.setContext(self),this.setAnimationLoop=function(E){$c=E,ue.setAnimationLoop(E),E===null?Ds.stop():Ds.start()},ue.addEventListener("sessionstart",dd),ue.addEventListener("sessionend",fd),this.render=function(E,F){if(F!==void 0&&F.isCamera!==!0){je("WebGLRenderer.render: camera is not an instance of THREE.Camera.");return}if(U===!0)return;k!==null&&k.renderStart(E,F);let $=ue.enabled===!0&&ue.isPresenting===!0,H=L!==null&&(re===null||$)&&L.begin(P,re);if(E.matrixWorldAutoUpdate===!0&&E.updateMatrixWorld(),F.parent===null&&F.matrixWorldAutoUpdate===!0&&F.updateMatrixWorld(),ue.enabled===!0&&ue.isPresenting===!0&&(L===null||L.isCompositing()===!1)&&(ue.cameraAutoUpdate===!0&&ue.updateCamera(F),F=ue.getCamera()),E.isScene===!0&&E.onBeforeRender(P,E,F,re),w=ee.get(E,b.length),w.init(F),w.state.textureUnits=et.getTextureUnits(),b.push(w),zt.multiplyMatrices(F.projectionMatrix,F.matrixWorldInverse),F.isArrayCamera?en.setFromArrayCamera(F):nt.setFromProjectionMatrix(zt,ai,F.reversedDepth),kn=this.localClippingEnabled,tn=te.init(this.clippingPlanes,kn),A=Se.get(E,x.length),A.init(),x.push(A),this.info.render.frame++,ue.enabled===!0&&ue.isPresenting===!0){let Ue=P.xr.getDepthSensingMesh();Ue!==null&&Zc(Ue,F,-1/0,P.sortObjects)}Zc(E,F,0,P.sortObjects),A.finish(),k!==null&&k.updateLights(w.state.lightsArray),P.sortObjects===!0&&A.sort(We,Rt),ii=ue.enabled===!1||ue.isPresenting===!1||ue.hasDepthSensing()===!1,ii&&N.addToRenderList(A,E),this.info.autoReset===!0&&this.info.reset(),tn===!0&&te.beginShadows();let G=w.state.shadowsArray;if(_e.render(G,E,F),tn===!0&&te.endShadows(),(H&&L.hasRenderPass())===!1){let Ue=A.opaque,be=A.transmissive;if(w.setupLights(),F.isArrayCamera){let Pe=F.cameras;if(be.length>0)for(let ke=0,tt=Pe.length;ke<tt;ke++){let ft=Pe[ke];md(Ue,be,E,ft)}ii&&N.render(E);for(let ke=0,tt=Pe.length;ke<tt;ke++){let ft=Pe[ke];pd(A,E,ft,ft.viewport)}}else be.length>0&&md(Ue,be,E,F),ii&&N.render(E),pd(A,E,F)}re!==null&&q===0&&(et.updateMultisampleRenderTarget(re),et.updateRenderTargetMipmap(re)),H&&L.end(P),E.isScene===!0&&E.onAfterRender(P,E,F),ve.resetDefaultState(),Z=-1,ne=null,b.pop(),b.length>0?(w=b[b.length-1],et.setTextureUnits(w.state.textureUnits),tn===!0&&te.setGlobalState(P.clippingPlanes,w.state.camera)):w=null,x.pop(),x.length>0?A=x[x.length-1]:A=null,k!==null&&k.renderEnd()};function Zc(E,F,$,H){if(E.visible===!1)return;if(E.layers.test(F.layers)){if(E.isGroup)$=E.renderOrder;else if(E.isLOD)E.autoUpdate===!0&&E.update(F);else if(E.isLight)w.pushLight(E),E.castShadow&&w.pushShadow(E);else if(E.isSprite){let Ue=F.isArrayCamera?en:nt;if(!E.frustumCulled||E.intersectsFrustum(Ue)){H&&an.setFromMatrixPosition(E.matrixWorld).applyMatrix4(zt);let be=he.update(E),Pe=E.material;Pe.visible&&A.push(E,be,Pe,$,an.z,null,F)}}else if(E.isMesh||E.isLine||E.isPoints){let Ue=F.isArrayCamera?en:nt;if(!E.frustumCulled||E.intersectsFrustum(Ue)){let be=he.update(E),Pe=E.material;if(H&&(E.boundingSphere!==void 0?(E.boundingSphere===null&&E.computeBoundingSphere(),an.copy(E.boundingSphere.center)):(be.boundingSphere===null&&be.computeBoundingSphere(),an.copy(be.boundingSphere.center)),an.applyMatrix4(E.matrixWorld).applyMatrix4(zt)),Array.isArray(Pe)){let ke=be.groups;for(let tt=0,ft=ke.length;tt<ft;tt++){let Oe=ke[tt],pt=Pe[Oe.materialIndex];pt&&pt.visible&&A.push(E,be,pt,$,an.z,Oe,F)}}else Pe.visible&&A.push(E,be,Pe,$,an.z,null,F)}}}let Ee=E.children;for(let Ue=0,be=Ee.length;Ue<be;Ue++)Zc(Ee[Ue],F,$,H)}function pd(E,F,$,H){let{opaque:G,transmissive:Ee,transparent:Ue}=E;w.setupLightsView($),tn===!0&&te.setGlobalState(P.clippingPlanes,$),H&&Te.viewport(oe.copy(H)),G.length>0&&pa(G,F,$),Ee.length>0&&pa(Ee,F,$),Ue.length>0&&pa(Ue,F,$),Te.buffers.depth.setTest(!0),Te.buffers.depth.setMask(!0),Te.buffers.color.setMask(!0),Te.setPolygonOffset(!1)}function md(E,F,$,H){if(($.isScene===!0?$.overrideMaterial:null)!==null)return;if(w.state.transmissionRenderTarget[H.id]===void 0){let Oe=Ot.has("EXT_color_buffer_half_float")||Ot.has("EXT_color_buffer_float");w.state.transmissionRenderTarget[H.id]=new sn(1,1,{generateMipmaps:!0,type:Oe?Qt:zn,minFilter:ui,samples:Math.max(4,Bt.samples),stencilBuffer:r,resolveDepthBuffer:!1,resolveStencilBuffer:!1,storeMultisampledDepthBuffer:!1,storeMultisampledStencilBuffer:!1,colorSpace:ht.workingColorSpace})}let Ee=w.state.transmissionRenderTarget[H.id],Ue=H.viewport||oe;Ee.setSize(Ue.z*P.transmissionResolutionScale,Ue.w*P.transmissionResolutionScale);let be=P.getRenderTarget(),Pe=P.getActiveCubeFace(),ke=P.getActiveMipmapLevel();P.setRenderTarget(Ee),P.getClearColor(Q),we=P.getClearAlpha(),we<1&&P.setClearColor(16777215,.5),P.clear(),ii&&N.render($);let tt=P.toneMapping;P.toneMapping=jn;let ft=H.viewport;if(H.viewport!==void 0&&(H.viewport=void 0),w.setupLightsView(H),tn===!0&&te.setGlobalState(P.clippingPlanes,H),pa(E,$,H),et.updateMultisampleRenderTarget(Ee),et.updateRenderTargetMipmap(Ee),Ot.has("WEBGL_multisampled_render_to_texture")===!1){let Oe=!1;for(let pt=0,$t=F.length;pt<$t;pt++){let Ct=F[pt],{object:At,geometry:_n,material:Be,group:In}=Ct;if(Be.side===wn&&At.layers.test(H.layers)){let yt=Be.side;Be.side=Wt,Be.needsUpdate=!0,gd(At,$,H,_n,Be,In),Be.side=yt,Be.needsUpdate=!0,Oe=!0}}Oe===!0&&(et.updateMultisampleRenderTarget(Ee),et.updateRenderTargetMipmap(Ee))}P.setRenderTarget(be,Pe,ke),P.setClearColor(Q,we),ft!==void 0&&(H.viewport=ft),P.toneMapping=tt}function pa(E,F,$){let H=F.isScene===!0?F.overrideMaterial:null;for(let G=0,Ee=E.length;G<Ee;G++){let Ue=E[G],{object:be,geometry:Pe,group:ke}=Ue,tt=Ue.material;tt.allowOverride===!0&&H!==null&&(tt=H),be.layers.test($.layers)&&gd(be,F,$,Pe,tt,ke)}}function gd(E,F,$,H,G,Ee){k!==null&&G.isNodeMaterial&&k.setObject(E,G),E.onBeforeRender(P,F,$,H,G,Ee),E.modelViewMatrix.multiplyMatrices($.matrixWorldInverse,E.matrixWorld),E.normalMatrix.getNormalMatrix(E.modelViewMatrix),G.onBeforeRender(P,F,$,H,E,Ee),G.transparent===!0&&G.side===wn&&G.forceSinglePass===!1?(G.side=Wt,G.needsUpdate=!0,P.renderBufferDirect($,F,H,G,E,Ee),G.side=xs,G.needsUpdate=!0,P.renderBufferDirect($,F,H,G,E,Ee),G.side=wn):P.renderBufferDirect($,F,H,G,E,Ee),E.onAfterRender(P,F,$,H,G,Ee)}function xd(E){let F=0;for(let $ of E)$.texture!==null&&F++;return F}function to(E,F,$){F.isScene!==!0&&(F=ni);let H=Je.get(E),G=w.state.lights,Ee=w.state.shadowsArray,Ue=G.state.version,be=se.getParameters(E,G.state,Ee,F,$,w.state.lightProbeGridArray),Pe=se.getProgramCacheKey(be),ke=H.programs;H.environment=E.isMeshStandardMaterial||E.isMeshLambertMaterial||E.isMeshPhongMaterial?F.environment:null,H.fog=F.fog;let tt=E.isMeshStandardMaterial||E.isMeshLambertMaterial&&!E.envMap||E.isMeshPhongMaterial&&!E.envMap;H.envMap=C.get(E.envMap||H.environment,tt),H.envMapRotation=H.environment!==null&&E.envMap===null?F.environmentRotation:E.envMapRotation,ke===void 0&&(E.addEventListener("dispose",Mt),ke=new Map,H.programs=ke,H.programVariants=new Map);let ft=ke.get(Pe);if(ft!==void 0){if(H.currentProgram===ft&&H.lightsStateVersion===Ue)return _d(E,be),ft}else be.uniforms=se.getUniforms(E),k!==null&&E.isNodeMaterial&&k.build(E,$,be),E.onBeforeCompile(be,P),ft=se.acquireProgram(be,Pe),ke.set(Pe,ft),H.uniforms=be.uniforms;let Oe=H.uniforms;return(!E.isShaderMaterial&&!E.isRawShaderMaterial||E.clipping===!0)&&(Oe.clippingPlanes=te.uniform),_d(E,be),H.needsLights=u0(E),H.lightsStateVersion=Ue,H.needsLights&&(Oe.ambientLightColor.value=G.state.ambient,Oe.lightProbe.value=G.state.probe,Oe.sunLights.value=G.state.sun,Oe.sunLightShadows.value=G.state.sunShadow,Oe.directionalLights.value=G.state.directional,Oe.directionalLightShadows.value=G.state.directionalShadow,Oe.spotLights.value=G.state.spot,Oe.spotLightShadows.value=G.state.spotShadow,Oe.rectAreaLights.value=G.state.rectArea,Oe.ltc_1.value=G.state.rectAreaLTC1,Oe.ltc_2.value=G.state.rectAreaLTC2,Oe.pointLights.value=G.state.point,Oe.pointLightShadows.value=G.state.pointShadow,Oe.hemisphereLights.value=G.state.hemi,Oe.sunShadowMatrix.value=G.state.sunShadowMatrix,Oe.sunShadowCascade.value=G.state.sunShadowCascade,Oe.directionalShadowMatrix.value=G.state.directionalShadowMatrix,Oe.spotLightMatrix.value=G.state.spotLightMatrix,Oe.spotLightMap.value=G.state.spotLightMap,Oe.pointShadowMatrix.value=G.state.pointShadowMatrix),H.numLightProbeGrids=xd(w.state.lightProbeGridArray),H.currentProgram=ft,H.uniformsList=null,ft}function l0(E,F,$,H,G){let Ee=Je.get(E),Ue=Ee.currentProgram.id+","+H+","+G,be=Ee.programVariants.get(Ue);return be===void 0?(be=to(E,F,$),Ee.programVariants.set(Ue,be)):(Ee.currentProgram=be,Ee.uniformsList=null,Ee.outputColorSpace=H,Ee.toneMapping=G),be}function vd(E){if(E.uniformsList===null){let F=E.currentProgram.getUniforms();E.uniformsList=Fr.seqWithValue(F.seq,E.uniforms)}return E.uniformsList}function _d(E,F){let $=Je.get(E);$.outputColorSpace=F.outputColorSpace,$.batching=F.batching,$.batchingColor=F.batchingColor,$.instancing=F.instancing,$.instancingColor=F.instancingColor,$.instancingMorph=F.instancingMorph,$.skinning=F.skinning,$.morphTargets=F.morphTargets,$.morphNormals=F.morphNormals,$.morphColors=F.morphColors,$.morphTargetsCount=F.morphTargetsCount,$.numClippingPlanes=F.numClippingPlanes,$.numIntersection=F.numClipIntersection,$.vertexAlphas=F.vertexAlphas,$.vertexTangents=F.vertexTangents,$.toneMapping=F.toneMapping}function c0(E,F,$,H,G){F.isScene!==!0&&(F=ni),et.resetTextureUnits();let Ee=F.fog,Ue=H.isMeshStandardMaterial||H.isMeshLambertMaterial||H.isMeshPhongMaterial?F.environment:null,be=re===null?P.outputColorSpace:re.isXRRenderTarget===!0?re.texture.colorSpace:ht.workingColorSpace,Pe=H.isMeshStandardMaterial||H.isMeshLambertMaterial&&!H.envMap||H.isMeshPhongMaterial&&!H.envMap,ke=C.get(H.envMap||Ue,Pe),tt=H.vertexColors===!0&&!!$.attributes.color&&$.attributes.color.itemSize===4,ft=!!$.attributes.tangent&&(!!H.normalMap||H.anisotropy>0),Oe=!!$.morphAttributes.position,pt=!!$.morphAttributes.normal,$t=!!$.morphAttributes.color,Ct=jn;H.toneMapped&&(re===null||re.isXRRenderTarget===!0)&&(Ct=P.toneMapping);let At=$.morphAttributes.position||$.morphAttributes.normal||$.morphAttributes.color,_n=At!==void 0?At.length:0,Be=Je.get(H),In=w.state.lights;if(tn===!0&&(kn===!0||E!==ne)){let Ht=E===ne&&H.id===Z;te.setState(H,E,Ht)}let yt=!1,Fs=!1;H.version===Be.__version?Be.needsLights&&Be.lightsStateVersion!==In.state.version||G.isBatchedMesh&&Be.batching===!1||!G.isBatchedMesh&&Be.batching===!0||G.isBatchedMesh&&Be.batchingColor===!0&&G._colorsTexture===null||G.isBatchedMesh&&Be.batchingColor===!1&&G._colorsTexture!==null||G.isInstancedMesh&&Be.instancing===!1||!G.isInstancedMesh&&Be.instancing===!0||G.isSkinnedMesh&&Be.skinning===!1||!G.isSkinnedMesh&&Be.skinning===!0||G.isInstancedMesh&&Be.instancingColor===!0&&G.instanceColor===null||G.isInstancedMesh&&Be.instancingColor===!1&&G.instanceColor!==null||G.isInstancedMesh&&Be.instancingMorph===!0&&G.morphTexture===null||G.isInstancedMesh&&Be.instancingMorph===!1&&G.morphTexture!==null||Be.envMap!==ke||H.fog===!0&&Be.fog!==Ee||Be.numClippingPlanes!==void 0&&(Be.numClippingPlanes!==te.numPlanes||Be.numIntersection!==te.numIntersection)||Be.vertexAlphas!==tt||Be.vertexTangents!==ft||Be.morphTargets!==Oe||Be.morphNormals!==pt||Be.morphColors!==$t||Be.morphTargetsCount!==_n||Be.numLightProbeGrids!==xd(w.state.lightProbeGridArray)?yt=!0:(Be.outputColorSpace!==be||Be.toneMapping!==Ct)&&(Fs=!0):(yt=!0,Be.__version=H.version);let yn=Be.currentProgram;(yt===!0||Fs===!0)&&(yn=Fs===!0?l0(H,F,G,be,Ct):to(H,F,G),k&&H.isNodeMaterial&&k.onUpdateProgram(H,yn,Be));let ma=!1,ss=!1,Us=!1,xt=yn.getUniforms(),dn=Be.uniforms;if(Te.useProgram(yn.program)&&(ma=!0,ss=!0,Us=!0),H.id!==Z&&(Z=H.id,ss=!0),ma||ne!==E){Te.buffers.depth.getReversed()&&E.reversedDepth!==!0&&(E._reversedDepth=!0,E.updateProjectionMatrix()),xt.setValue(z,"projectionMatrix",E.projectionMatrix),xt.setValue(z,"viewMatrix",E.matrixWorldInverse);let cn=xt.map.cameraPosition;cn!==void 0&&cn.setValue(z,Mi.setFromMatrixPosition(E.matrixWorld)),Bt.logarithmicDepthBuffer&&xt.setValue(z,"logDepthBufFC",2/(Math.log(E.far+1)/Math.LN2)),(H.isMeshPhongMaterial||H.isMeshToonMaterial||H.isMeshLambertMaterial||H.isMeshBasicMaterial||H.isMeshStandardMaterial||H.isShaderMaterial)&&xt.setValue(z,"isOrthographic",E.isOrthographicCamera===!0),ne!==E&&(ne=E,ss=!0,Us=!0)}if(Be.needsLights&&(In.state.sunShadowMap.length>0&&xt.setValue(z,"sunShadowMap",In.state.sunShadowMap,et),In.state.directionalShadowMap.length>0&&xt.setValue(z,"directionalShadowMap",In.state.directionalShadowMap,et),In.state.spotShadowMap.length>0&&xt.setValue(z,"spotShadowMap",In.state.spotShadowMap,et),In.state.pointShadowMap.length>0&&xt.setValue(z,"pointShadowMap",In.state.pointShadowMap,et)),G.isSkinnedMesh){xt.setOptional(z,G,"bindMatrix"),xt.setOptional(z,G,"bindMatrixInverse");let Ht=G.skeleton;Ht&&(Ht.boneTexture===null&&Ht.computeBoneTexture(),xt.setValue(z,"boneTexture",Ht.boneTexture,et))}G.isBatchedMesh&&(xt.setOptional(z,G,"batchingTexture"),xt.setValue(z,"batchingTexture",G._matricesTexture,et),xt.setOptional(z,G,"batchingIdTexture"),xt.setValue(z,"batchingIdTexture",G._indirectTexture,et),xt.setOptional(z,G,"batchingColorTexture"),G._colorsTexture!==null&&xt.setValue(z,"batchingColorTexture",G._colorsTexture,et));let fi=$.morphAttributes;if((fi.position!==void 0||fi.normal!==void 0||fi.color!==void 0)&&ie.update(G,$,yn),(ss||Be.receiveShadow!==G.receiveShadow)&&(Be.receiveShadow=G.receiveShadow,xt.setValue(z,"receiveShadow",G.receiveShadow)),(H.isMeshStandardMaterial||H.isMeshLambertMaterial||H.isMeshPhongMaterial)&&H.envMap===null&&F.environment!==null&&(dn.envMapIntensity.value=F.environmentIntensity),dn.dfgLUT!==void 0&&(dn.dfgLUT.value=Xy()),ss){if(xt.setValue(z,"toneMappingExposure",P.toneMappingExposure),Be.needsLights&&h0(dn,Us),Ee&&H.fog===!0&&xe.refreshFogUniforms(dn,Ee),xe.refreshMaterialUniforms(dn,H,ge,Ie,w.state.transmissionRenderTarget[E.id]),Be.needsLights&&Be.numLightProbeGrids>0){let Ht=y,cn=0;for(let Fi of w.state.lightProbeGridArray)Fi.texture!==null&&(Ht.textures[cn]=Fi.texture,Ht.min[cn]=Fi.boundingBox.min,Ht.max[cn]=Fi.boundingBox.max,Ht.resolution[cn]=Fi.resolution,cn++);for(let Fi in Ht)Ht[Fi].length=cn;dn.probesSH.value=Ht.textures,dn.probesMin.value=Ht.min,dn.probesMax.value=Ht.max,dn.probesResolution.value=Ht.resolution}Fr.upload(z,vd(Be),dn,et)}if(H.isShaderMaterial&&H.uniformsNeedUpdate===!0&&(Fr.upload(z,vd(Be),dn,et),H.uniformsNeedUpdate=!1),H.isSpriteMaterial&&xt.setValue(z,"center",G.center),xt.setValue(z,"modelViewMatrix",G.modelViewMatrix),xt.setValue(z,"normalMatrix",G.normalMatrix),xt.setValue(z,"modelMatrix",G.matrixWorld),H.uniformsGroups!==void 0){let Ht=H.uniformsGroups;for(let cn=0,Fi=Ht.length;cn<Fi;cn++){let Md=Ht[cn];He.update(Md,yn),He.bind(Md,yn)}}return yn}function h0(E,F){E.ambientLightColor.needsUpdate=F,E.lightProbe.needsUpdate=F,E.sunLights.needsUpdate=F,E.sunLightShadows.needsUpdate=F,E.directionalLights.needsUpdate=F,E.directionalLightShadows.needsUpdate=F,E.pointLights.needsUpdate=F,E.pointLightShadows.needsUpdate=F,E.spotLights.needsUpdate=F,E.spotLightShadows.needsUpdate=F,E.rectAreaLights.needsUpdate=F,E.hemisphereLights.needsUpdate=F}function u0(E){return E.isMeshLambertMaterial||E.isMeshToonMaterial||E.isMeshPhongMaterial||E.isMeshStandardMaterial||E.isShadowMaterial||E.isShaderMaterial&&E.lights===!0}this.getActiveCubeFace=function(){return J},this.getActiveMipmapLevel=function(){return q},this.getRenderTarget=function(){return re},this.setRenderTargetTextures=function(E,F,$){let H=Je.get(E);H.__autoAllocateDepthBuffer=E.resolveDepthBuffer===!1,H.__autoAllocateDepthBuffer===!1&&(H.__useRenderToTexture=!1),Je.get(E.texture).__webglTexture=F,Je.get(E.depthTexture).__webglTexture=H.__autoAllocateDepthBuffer?void 0:$,H.__hasExternalTextures=!0},this.setRenderTargetFramebuffer=function(E,F){let $=Je.get(E);$.__webglFramebuffer=F,$.__useDefaultFramebuffer=F===void 0},this.setRenderTarget=function(E,F=0,$=0){re=E,J=F,q=$;let H=null,G=!1,Ee=!1;if(E){let be=Je.get(E);if(be.__useDefaultFramebuffer!==void 0){Te.bindFramebuffer(z.FRAMEBUFFER,be.__webglFramebuffer),oe.copy(E.viewport),Le.copy(E.scissor),Ge=E.scissorTest,Te.viewport(oe),Te.scissor(Le),Te.setScissorTest(Ge),Z=-1;return}else if(be.__webglFramebuffer===void 0)et.setupRenderTarget(E);else if(be.__hasExternalTextures)et.rebindTextures(E,Je.get(E.texture).__webglTexture,Je.get(E.depthTexture).__webglTexture);else if(E.depthBuffer){let tt=E.depthTexture;if(be.__boundDepthTexture!==tt){if(tt!==null&&Je.has(tt)&&(E.width!==tt.image.width||E.height!==tt.image.height))throw new Error("THREE.WebGLRenderer: Attached DepthTexture is initialized to the incorrect size.");et.setupDepthRenderbuffer(E)}}let Pe=E.texture;(Pe.isData3DTexture||Pe.isDataArrayTexture||Pe.isCompressedArrayTexture)&&(Ee=!0);let ke=Je.get(E).__webglFramebuffer;E.isWebGLCubeRenderTarget?(Array.isArray(ke[F])?H=ke[F][$]:H=ke[F],G=!0):E.samples>0&&et.useMultisampledRTT(E)===!1?H=Je.get(E).__webglMultisampledFramebuffer:Array.isArray(ke)?H=ke[$]:H=ke,oe.copy(E.viewport),Le.copy(E.scissor),Ge=E.scissorTest}else oe.copy(Ve).multiplyScalar(ge).floor(),Le.copy(at).multiplyScalar(ge).floor(),Ge=gt;if($!==0&&(H=W),Te.bindFramebuffer(z.FRAMEBUFFER,H)&&Te.drawBuffers(E,H),Te.viewport(oe),Te.scissor(Le),Te.setScissorTest(Ge),G){let be=Je.get(E.texture);z.framebufferTexture2D(z.FRAMEBUFFER,z.COLOR_ATTACHMENT0,z.TEXTURE_CUBE_MAP_POSITIVE_X+F,be.__webglTexture,$)}else if(Ee){let be=F;for(let Pe=0;Pe<E.textures.length;Pe++){let ke=Je.get(E.textures[Pe]);z.framebufferTextureLayer(z.FRAMEBUFFER,z.COLOR_ATTACHMENT0+Pe,ke.__webglTexture,$,be)}}else if(E!==null&&$!==0){let be=Je.get(E.texture);z.framebufferTexture2D(z.FRAMEBUFFER,z.COLOR_ATTACHMENT0,z.TEXTURE_2D,be.__webglTexture,$)}Z=-1};function yd(E){let F=Je.get(E);return(F.__readFormat!==E.format||F.__readType!==E.type)&&(F.__readFormat=E.format,F.__readType=E.type,F.__formatReadable=Bt.textureFormatReadable(E.format),F.__typeReadable=Bt.textureTypeReadable(E.type)),F}this.readRenderTargetPixels=function(E,F,$,H,G,Ee,Ue,be=0){if(!(E&&E.isWebGLRenderTarget)){je("WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.");return}let Pe=Je.get(E).__webglFramebuffer;if(E.isWebGLCubeRenderTarget&&Ue!==void 0&&(Pe=Pe[Ue],Array.isArray(Pe)&&(Pe=Pe[0])),Pe){Te.bindFramebuffer(z.FRAMEBUFFER,Pe);try{let ke=E.textures[be],tt=ke.format,ft=ke.type;E.textures.length>1&&z.readBuffer(z.COLOR_ATTACHMENT0+be);let Oe=yd(ke);if(Oe.__formatReadable===!1){je("WebGLRenderer.readRenderTargetPixels: renderTarget is not in RGBA or implementation defined format.");return}if(Oe.__typeReadable===!1){je("WebGLRenderer.readRenderTargetPixels: renderTarget is not in UnsignedByteType or implementation defined type.");return}F>=0&&F<=E.width-H&&$>=0&&$<=E.height-G&&z.readPixels(F,$,H,G,pe.convert(tt),pe.convert(ft),Ee)}finally{let ke=re!==null?Je.get(re).__webglFramebuffer:null;Te.bindFramebuffer(z.FRAMEBUFFER,ke)}}},this.readRenderTargetPixelsAsync=async function(E,F,$,H,G,Ee,Ue,be=0){if(!(E&&E.isWebGLRenderTarget))throw new Error("THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.");let Pe=Je.get(E).__webglFramebuffer;if(E.isWebGLCubeRenderTarget&&Ue!==void 0&&(Pe=Pe[Ue],Array.isArray(Pe)&&(Pe=Pe[0])),Pe)if(F>=0&&F<=E.width-H&&$>=0&&$<=E.height-G){Te.bindFramebuffer(z.FRAMEBUFFER,Pe);let ke=E.textures[be],tt=ke.format,ft=ke.type;E.textures.length>1&&z.readBuffer(z.COLOR_ATTACHMENT0+be);let Oe=yd(ke);if(Oe.__formatReadable===!1)throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in RGBA or implementation defined format.");if(Oe.__typeReadable===!1)throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in UnsignedByteType or implementation defined type.");let pt=z.createBuffer();z.bindBuffer(z.PIXEL_PACK_BUFFER,pt),z.bufferData(z.PIXEL_PACK_BUFFER,Ee.byteLength,z.STREAM_READ),z.readPixels(F,$,H,G,pe.convert(tt),pe.convert(ft),0),z.bindBuffer(z.PIXEL_PACK_BUFFER,null);let $t=re!==null?Je.get(re).__webglFramebuffer:null;Te.bindFramebuffer(z.FRAMEBUFFER,$t);let Ct=z.fenceSync(z.SYNC_GPU_COMMANDS_COMPLETE,0);return z.flush(),await Hf(z,Ct,4),z.bindBuffer(z.PIXEL_PACK_BUFFER,pt),z.getBufferSubData(z.PIXEL_PACK_BUFFER,0,Ee),z.bindBuffer(z.PIXEL_PACK_BUFFER,null),z.deleteBuffer(pt),z.deleteSync(Ct),Ee}else throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: requested read bounds are out of range.")},this.copyFramebufferToTexture=function(E,F=null,$=0){let H=Math.pow(2,-$),G=Math.floor(E.image.width*H),Ee=Math.floor(E.image.height*H),Ue=F!==null?F.x:0,be=F!==null?F.y:0;et.setTexture2D(E,0),z.copyTexSubImage2D(z.TEXTURE_2D,$,0,0,Ue,be,G,Ee),Te.unbindTexture()},this.copyTextureToTexture=function(E,F,$=null,H=null,G=0,Ee=0){let Ue,be,Pe,ke,tt,ft,Oe,pt,$t,Ct=E.isCompressedTexture?E.mipmaps[Ee]:E.image;if($!==null)Ue=$.max.x-$.min.x,be=$.max.y-$.min.y,Pe=$.isBox3?$.max.z-$.min.z:1,ke=$.min.x,tt=$.min.y,ft=$.isBox3?$.min.z:0;else{let xt=Math.pow(2,-G);Ue=Math.floor(Ct.width*xt),be=Math.floor(Ct.height*xt),E.isDataArrayTexture?Pe=Ct.depth:E.isData3DTexture?Pe=Math.floor(Ct.depth*xt):Pe=1,ke=0,tt=0,ft=0}H!==null?(Oe=H.x,pt=H.y,$t=H.z):(Oe=0,pt=0,$t=0);let At=pe.convert(F.format),_n=pe.convert(F.type),Be;F.isData3DTexture?(et.setTexture3D(F,0),Be=z.TEXTURE_3D):F.isDataArrayTexture||F.isCompressedArrayTexture?(et.setTexture2DArray(F,0),Be=z.TEXTURE_2D_ARRAY):(et.setTexture2D(F,0),Be=z.TEXTURE_2D),Te.activeTexture(z.TEXTURE0),Te.pixelStorei(z.UNPACK_FLIP_Y_WEBGL,F.flipY),Te.pixelStorei(z.UNPACK_PREMULTIPLY_ALPHA_WEBGL,F.premultiplyAlpha),Te.pixelStorei(z.UNPACK_ALIGNMENT,F.unpackAlignment);let In=Te.getParameter(z.UNPACK_ROW_LENGTH),yt=Te.getParameter(z.UNPACK_IMAGE_HEIGHT),Fs=Te.getParameter(z.UNPACK_SKIP_PIXELS),yn=Te.getParameter(z.UNPACK_SKIP_ROWS),ma=Te.getParameter(z.UNPACK_SKIP_IMAGES);Te.pixelStorei(z.UNPACK_ROW_LENGTH,Ct.width),Te.pixelStorei(z.UNPACK_IMAGE_HEIGHT,Ct.height),Te.pixelStorei(z.UNPACK_SKIP_PIXELS,ke),Te.pixelStorei(z.UNPACK_SKIP_ROWS,tt),Te.pixelStorei(z.UNPACK_SKIP_IMAGES,ft);let ss=E.isDataArrayTexture||E.isData3DTexture,Us=F.isDataArrayTexture||F.isData3DTexture;if(E.isDepthTexture){let xt=Je.get(E),dn=Je.get(F),fi=Je.get(xt.__renderTarget),Ht=Je.get(dn.__renderTarget);Te.bindFramebuffer(z.READ_FRAMEBUFFER,fi.__webglFramebuffer),Te.bindFramebuffer(z.DRAW_FRAMEBUFFER,Ht.__webglFramebuffer);for(let cn=0;cn<Pe;cn++)ss&&(z.framebufferTextureLayer(z.READ_FRAMEBUFFER,z.COLOR_ATTACHMENT0,Je.get(E).__webglTexture,G,ft+cn),z.framebufferTextureLayer(z.DRAW_FRAMEBUFFER,z.COLOR_ATTACHMENT0,Je.get(F).__webglTexture,Ee,$t+cn)),z.blitFramebuffer(ke,tt,ke+Ue,tt+be,Oe,pt,Oe+Ue,pt+be,z.DEPTH_BUFFER_BIT,z.NEAREST);Te.bindFramebuffer(z.READ_FRAMEBUFFER,null),Te.bindFramebuffer(z.DRAW_FRAMEBUFFER,null)}else if(G!==0||E.isRenderTargetTexture||Je.has(E)){let xt=Je.get(E),dn=Je.get(F);Te.bindFramebuffer(z.READ_FRAMEBUFFER,I),Te.bindFramebuffer(z.DRAW_FRAMEBUFFER,X);for(let fi=0;fi<Pe;fi++)ss?z.framebufferTextureLayer(z.READ_FRAMEBUFFER,z.COLOR_ATTACHMENT0,xt.__webglTexture,G,ft+fi):z.framebufferTexture2D(z.READ_FRAMEBUFFER,z.COLOR_ATTACHMENT0,z.TEXTURE_2D,xt.__webglTexture,G),Us?z.framebufferTextureLayer(z.DRAW_FRAMEBUFFER,z.COLOR_ATTACHMENT0,dn.__webglTexture,Ee,$t+fi):z.framebufferTexture2D(z.DRAW_FRAMEBUFFER,z.COLOR_ATTACHMENT0,z.TEXTURE_2D,dn.__webglTexture,Ee),G!==0?z.blitFramebuffer(ke,tt,ke+Ue,tt+be,Oe,pt,Oe+Ue,pt+be,z.COLOR_BUFFER_BIT,z.NEAREST):Us?z.copyTexSubImage3D(Be,Ee,Oe,pt,$t+fi,ke,tt,Ue,be):z.copyTexSubImage2D(Be,Ee,Oe,pt,ke,tt,Ue,be);Te.bindFramebuffer(z.READ_FRAMEBUFFER,null),Te.bindFramebuffer(z.DRAW_FRAMEBUFFER,null)}else Us?E.isDataTexture||E.isData3DTexture?z.texSubImage3D(Be,Ee,Oe,pt,$t,Ue,be,Pe,At,_n,Ct.data):F.isCompressedArrayTexture?z.compressedTexSubImage3D(Be,Ee,Oe,pt,$t,Ue,be,Pe,At,Ct.data):z.texSubImage3D(Be,Ee,Oe,pt,$t,Ue,be,Pe,At,_n,Ct):E.isDataTexture?z.texSubImage2D(z.TEXTURE_2D,Ee,Oe,pt,Ue,be,At,_n,Ct.data):E.isCompressedTexture?z.compressedTexSubImage2D(z.TEXTURE_2D,Ee,Oe,pt,Ct.width,Ct.height,At,Ct.data):z.texSubImage2D(z.TEXTURE_2D,Ee,Oe,pt,Ue,be,At,_n,Ct);Te.pixelStorei(z.UNPACK_ROW_LENGTH,In),Te.pixelStorei(z.UNPACK_IMAGE_HEIGHT,yt),Te.pixelStorei(z.UNPACK_SKIP_PIXELS,Fs),Te.pixelStorei(z.UNPACK_SKIP_ROWS,yn),Te.pixelStorei(z.UNPACK_SKIP_IMAGES,ma),Ee===0&&F.generateMipmaps===!0&&F.mipmapsAutoUpdate===!0&&z.generateMipmap(Be),Te.unbindTexture()},this.initRenderTarget=function(E){Je.get(E).__webglFramebuffer===void 0&&et.setupRenderTarget(E)},this.initTexture=function(E){E.isCubeTexture?et.setTextureCube(E,0):E.isData3DTexture?et.setTexture3D(E,0):E.isDataArrayTexture||E.isCompressedArrayTexture?et.setTexture2DArray(E,0):et.setTexture2D(E,0),Te.unbindTexture()},this.resetState=function(){J=0,q=0,re=null,Te.reset(),ve.reset()},typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("observe",{detail:this}))}get coordinateSystem(){return ai}get outputColorSpace(){return this._outputColorSpace}set outputColorSpace(e){this._outputColorSpace=e;let t=this.getContext();t.drawingBufferColorSpace=ht._getDrawingBufferColorSpace(e),t.unpackColorSpace=ht._getUnpackColorSpace()}};var Br={name:"CopyShader",uniforms:{tDiffuse:{value:null},opacity:{value:1}},vertexShader:`

		varying vec2 vUv;

		void main() {

			vUv = uv;
			gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );

		}`,fragmentShader:`

		uniform float opacity;

		uniform sampler2D tDiffuse;

		varying vec2 vUv;

		void main() {

			vec4 texel = texture2D( tDiffuse, vUv );
			gl_FragColor = opacity * texel;


		}`};var Kn=class{constructor(){this.isPass=!0,this.enabled=!0,this.needsSwap=!0,this.clear=!1,this.renderToScreen=!1}setSize(){}render(){console.error("THREE.Pass: .render() must be implemented in derived pass.")}dispose(){}},qy=new $s(-1,1,1,-1,0,1),mu=class extends ut{constructor(){super(),this.setAttribute("position",new ze([-1,3,0,-1,-1,0,3,-1,0],3)),this.setAttribute("uv",new ze([0,2,0,0,2,0],2))}},Yy=new mu,Ms=class{constructor(e){this._mesh=new me(Yy,e)}dispose(){this._mesh.geometry.dispose()}render(e){e.render(this._mesh,qy)}get material(){return this._mesh.material}set material(e){this._mesh.material=e}};var xc=class extends Kn{constructor(e,t="tDiffuse"){super(),this.textureID=t,this.uniforms=null,this.material=null,e instanceof It?(this.uniforms=e.uniforms,this.material=e):e&&(this.uniforms=Ki.clone(e.uniforms),this.material=new It({name:e.name!==void 0?e.name:"unspecified",defines:Object.assign({},e.defines),uniforms:this.uniforms,vertexShader:e.vertexShader,fragmentShader:e.fragmentShader})),this._fsQuad=new Ms(this.material)}render(e,t,i){this.uniforms[this.textureID]&&(this.uniforms[this.textureID].value=i.texture),this._fsQuad.material=this.material,this.renderToScreen?(e.setRenderTarget(null),this._fsQuad.render(e)):(e.setRenderTarget(t),this.clear&&e.clear(e.autoClearColor,e.autoClearDepth,e.autoClearStencil),this._fsQuad.render(e))}dispose(){this.material.dispose(),this._fsQuad.dispose()}};var jo=class extends Kn{constructor(e,t){super(),this.scene=e,this.camera=t,this.clear=!0,this.needsSwap=!1,this.inverse=!1}render(e,t,i){let s=e.getContext(),r=e.state;r.buffers.color.setMask(!1),r.buffers.depth.setMask(!1),r.buffers.color.setLocked(!0),r.buffers.depth.setLocked(!0);let o,a;this.inverse?(o=0,a=1):(o=1,a=0),r.buffers.stencil.setTest(!0),r.buffers.stencil.setOp(s.REPLACE,s.REPLACE,s.REPLACE),r.buffers.stencil.setFunc(s.ALWAYS,o,4294967295),r.buffers.stencil.setClear(a),r.buffers.stencil.setLocked(!0),e.setRenderTarget(i),this.clear&&e.clear(),e.render(this.scene,this.camera),e.setRenderTarget(t),this.clear&&e.clear(),e.render(this.scene,this.camera),r.buffers.color.setLocked(!1),r.buffers.depth.setLocked(!1),r.buffers.color.setMask(!0),r.buffers.depth.setMask(!0),r.buffers.stencil.setLocked(!1),r.buffers.stencil.setFunc(s.EQUAL,1,4294967295),r.buffers.stencil.setOp(s.KEEP,s.KEEP,s.KEEP),r.buffers.stencil.setLocked(!0)}},vc=class extends Kn{constructor(){super(),this.needsSwap=!1}render(e){e.state.buffers.stencil.setLocked(!1),e.state.buffers.stencil.setTest(!1)}};var _c=class{constructor(e,t){if(this.renderer=e,this._pixelRatio=e.getPixelRatio(),t===void 0){let i=e.getSize(new ce);this._width=i.width,this._height=i.height,t=new sn(this._width*this._pixelRatio,this._height*this._pixelRatio,{type:Qt}),t.texture.name="EffectComposer.rt1"}else this._width=t.width,this._height=t.height;this.renderTarget1=t,this.renderTarget2=t.clone(),this.renderTarget2.texture.name="EffectComposer.rt2",this.writeBuffer=this.renderTarget1,this.readBuffer=this.renderTarget2,this.renderToScreen=!0,this.passes=[],this.copyPass=new xc(Br),this.copyPass.material.blending=$i,this.timer=new No}swapBuffers(){let e=this.readBuffer;this.readBuffer=this.writeBuffer,this.writeBuffer=e}addPass(e){this.passes.push(e),e.setSize(this._width*this._pixelRatio,this._height*this._pixelRatio)}insertPass(e,t){this.passes.splice(t,0,e),e.setSize(this._width*this._pixelRatio,this._height*this._pixelRatio)}removePass(e){let t=this.passes.indexOf(e);t!==-1&&this.passes.splice(t,1)}isLastEnabledPass(e){for(let t=e+1;t<this.passes.length;t++)if(this.passes[t].enabled)return!1;return!0}render(e){this.timer.update(),e===void 0&&(e=this.timer.getDelta());let t=this.renderer.getRenderTarget(),i=!1;for(let s=0,r=this.passes.length;s<r;s++){let o=this.passes[s];if(o.enabled!==!1){if(o.renderToScreen=this.renderToScreen&&this.isLastEnabledPass(s),o.render(this.renderer,this.writeBuffer,this.readBuffer,e,i),o.needsSwap){if(i){let a=this.renderer.getContext(),l=this.renderer.state.buffers.stencil;l.setFunc(a.NOTEQUAL,1,4294967295),this.copyPass.render(this.renderer,this.writeBuffer,this.readBuffer,e),l.setFunc(a.EQUAL,1,4294967295)}this.swapBuffers()}jo!==void 0&&(o instanceof jo?i=!0:o instanceof vc&&(i=!1))}}this.renderer.setRenderTarget(t)}reset(e){if(e===void 0){let t=this.renderer.getSize(new ce);this._pixelRatio=this.renderer.getPixelRatio(),this._width=t.width,this._height=t.height,e=this.renderTarget1.clone(),e.setSize(this._width*this._pixelRatio,this._height*this._pixelRatio)}this.renderTarget1.dispose(),this.renderTarget2.dispose(),this.renderTarget1=e,this.renderTarget2=e.clone(),this.writeBuffer=this.renderTarget1,this.readBuffer=this.renderTarget2}setSize(e,t){this._width=e,this._height=t;let i=this._width*this._pixelRatio,s=this._height*this._pixelRatio;this.renderTarget1.setSize(i,s),this.renderTarget2.setSize(i,s);for(let r=0;r<this.passes.length;r++)this.passes[r].setSize(i,s)}setPixelRatio(e){this._pixelRatio=e,this.setSize(this._width,this._height)}dispose(){this.renderTarget1.dispose(),this.renderTarget2.dispose(),this.copyPass.dispose()}};var yc=class extends Kn{constructor(e,t,i=null,s=null,r=null){super(),this.scene=e,this.camera=t,this.overrideMaterial=i,this.clearColor=s,this.clearAlpha=r,this.clear=!0,this.clearDepth=!1,this.needsSwap=!1,this.isRenderPass=!0,this._oldClearColor=new Ne}render(e,t,i){let s=e.autoClear;e.autoClear=!1;let r,o;this.overrideMaterial!==null&&(o=this.scene.overrideMaterial,this.scene.overrideMaterial=this.overrideMaterial),this.clearColor!==null&&(e.getClearColor(this._oldClearColor),e.setClearColor(this.clearColor,e.getClearAlpha())),this.clearAlpha!==null&&(r=e.getClearAlpha(),e.setClearAlpha(this.clearAlpha)),this.clearDepth==!0&&e.clearDepth(),e.setRenderTarget(this.renderToScreen?null:i),this.clear===!0&&e.clear(e.autoClearColor,e.autoClearDepth,e.autoClearStencil),e.render(this.scene,this.camera),this.clearColor!==null&&e.setClearColor(this._oldClearColor),this.clearAlpha!==null&&e.setClearAlpha(r),this.overrideMaterial!==null&&(this.scene.overrideMaterial=o),e.autoClear=s}};var wp={name:"LuminosityHighPassShader",uniforms:{tDiffuse:{value:null},luminosityThreshold:{value:1},smoothWidth:{value:1},defaultColor:{value:new Ne(0)},defaultOpacity:{value:0}},vertexShader:`

		varying vec2 vUv;

		void main() {

			vUv = uv;

			gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );

		}`,fragmentShader:`

		uniform sampler2D tDiffuse;
		uniform vec3 defaultColor;
		uniform float defaultOpacity;
		uniform float luminosityThreshold;
		uniform float smoothWidth;

		varying vec2 vUv;

		void main() {

			vec4 texel = texture2D( tDiffuse, vUv );

			float v = luminance( texel.xyz );

			vec4 outputColor = vec4( defaultColor.rgb, defaultOpacity );

			float alpha = smoothstep( luminosityThreshold, luminosityThreshold + smoothWidth, v );

			gl_FragColor = mix( outputColor, texel, alpha );

		}`};var kr=class n extends Kn{constructor(e,t=1,i,s){super(),this.strength=t,this.radius=i,this.threshold=s,this.resolution=e!==void 0?new ce(e.x,e.y):new ce(256,256),this.clearColor=new Ne(0,0,0),this.needsSwap=!1,this.renderTargetsHorizontal=[],this.renderTargetsVertical=[],this.nMips=5;let r=Math.round(this.resolution.x/2),o=Math.round(this.resolution.y/2);this.renderTargetBright=new sn(r,o,{type:Qt,depthBuffer:!1}),this.renderTargetBright.texture.name="UnrealBloomPass.bright",this.renderTargetBright.texture.generateMipmaps=!1;for(let h=0;h<this.nMips;h++){let d=new sn(r,o,{type:Qt,depthBuffer:!1});d.texture.name="UnrealBloomPass.h"+h,d.texture.generateMipmaps=!1,this.renderTargetsHorizontal.push(d);let u=new sn(r,o,{type:Qt,depthBuffer:!1});u.texture.name="UnrealBloomPass.v"+h,u.texture.generateMipmaps=!1,this.renderTargetsVertical.push(u),r=Math.round(r/2),o=Math.round(o/2)}let a=wp;this.highPassUniforms=Ki.clone(a.uniforms),this.highPassUniforms.luminosityThreshold.value=s,this.highPassUniforms.smoothWidth.value=.01,this.materialHighPassFilter=new It({uniforms:this.highPassUniforms,vertexShader:a.vertexShader,fragmentShader:a.fragmentShader}),this.separableBlurMaterials=[];let l=[6,10,14,18,22];r=Math.round(this.resolution.x/2),o=Math.round(this.resolution.y/2);for(let h=0;h<this.nMips;h++)this.separableBlurMaterials.push(this._getSeparableBlurMaterial(l[h])),this.separableBlurMaterials[h].uniforms.invSize.value=new ce(1/r,1/o),r=Math.round(r/2),o=Math.round(o/2);this.compositeMaterial=this._getCompositeMaterial(this.nMips),this.compositeMaterial.uniforms.blurTexture1.value=this.renderTargetsVertical[0].texture,this.compositeMaterial.uniforms.blurTexture2.value=this.renderTargetsVertical[1].texture,this.compositeMaterial.uniforms.blurTexture3.value=this.renderTargetsVertical[2].texture,this.compositeMaterial.uniforms.blurTexture4.value=this.renderTargetsVertical[3].texture,this.compositeMaterial.uniforms.blurTexture5.value=this.renderTargetsVertical[4].texture,this.compositeMaterial.uniforms.bloomStrength.value=t,this.compositeMaterial.uniforms.bloomRadius.value=.1;let c=[1,.8,.6,.4,.2];this.compositeMaterial.uniforms.bloomFactors.value=c,this.bloomTintColors=[new M(1,1,1),new M(1,1,1),new M(1,1,1),new M(1,1,1),new M(1,1,1)],this.compositeMaterial.uniforms.bloomTintColors.value=this.bloomTintColors,this.copyUniforms=Ki.clone(Br.uniforms),this.blendMaterial=new It({uniforms:this.copyUniforms,vertexShader:Br.vertexShader,fragmentShader:Br.fragmentShader,premultipliedAlpha:!0,blending:Ci,depthTest:!1,depthWrite:!1,transparent:!0}),this._oldClearColor=new Ne,this._oldClearAlpha=1,this._basic=new En,this._fsQuad=new Ms(null)}dispose(){for(let e=0;e<this.renderTargetsHorizontal.length;e++)this.renderTargetsHorizontal[e].dispose();for(let e=0;e<this.renderTargetsVertical.length;e++)this.renderTargetsVertical[e].dispose();this.renderTargetBright.dispose();for(let e=0;e<this.separableBlurMaterials.length;e++)this.separableBlurMaterials[e].dispose();this.compositeMaterial.dispose(),this.blendMaterial.dispose(),this._basic.dispose(),this._fsQuad.dispose()}setSize(e,t){let i=Math.round(e/2),s=Math.round(t/2);this.renderTargetBright.setSize(i,s);for(let r=0;r<this.nMips;r++)this.renderTargetsHorizontal[r].setSize(i,s),this.renderTargetsVertical[r].setSize(i,s),this.separableBlurMaterials[r].uniforms.invSize.value=new ce(1/i,1/s),i=Math.round(i/2),s=Math.round(s/2)}render(e,t,i,s,r){e.getClearColor(this._oldClearColor),this._oldClearAlpha=e.getClearAlpha();let o=e.autoClear;e.autoClear=!1,e.setClearColor(this.clearColor,0),r&&e.state.buffers.stencil.setTest(!1),this.renderToScreen&&(this._fsQuad.material=this._basic,this._basic.map=i.texture,e.setRenderTarget(null),e.clear(),this._fsQuad.render(e)),this.highPassUniforms.tDiffuse.value=i.texture,this.highPassUniforms.luminosityThreshold.value=this.threshold,this._fsQuad.material=this.materialHighPassFilter,e.setRenderTarget(this.renderTargetBright),e.clear(),this._fsQuad.render(e);let a=this.renderTargetBright;for(let l=0;l<this.nMips;l++)this._fsQuad.material=this.separableBlurMaterials[l],this.separableBlurMaterials[l].uniforms.colorTexture.value=a.texture,this.separableBlurMaterials[l].uniforms.direction.value=n.BlurDirectionX,e.setRenderTarget(this.renderTargetsHorizontal[l]),e.clear(),this._fsQuad.render(e),this.separableBlurMaterials[l].uniforms.colorTexture.value=this.renderTargetsHorizontal[l].texture,this.separableBlurMaterials[l].uniforms.direction.value=n.BlurDirectionY,e.setRenderTarget(this.renderTargetsVertical[l]),e.clear(),this._fsQuad.render(e),a=this.renderTargetsVertical[l];this._fsQuad.material=this.compositeMaterial,this.compositeMaterial.uniforms.bloomStrength.value=this.strength,this.compositeMaterial.uniforms.bloomRadius.value=this.radius,this.compositeMaterial.uniforms.bloomTintColors.value=this.bloomTintColors,e.setRenderTarget(this.renderTargetsHorizontal[0]),e.clear(),this._fsQuad.render(e),this._fsQuad.material=this.blendMaterial,this.copyUniforms.tDiffuse.value=this.renderTargetsHorizontal[0].texture,r&&e.state.buffers.stencil.setTest(!0),this.renderToScreen?(e.setRenderTarget(null),this._fsQuad.render(e)):(e.setRenderTarget(i),this._fsQuad.render(e)),e.setClearColor(this._oldClearColor,this._oldClearAlpha),e.autoClear=o}_getSeparableBlurMaterial(e){let t=[],i=e/3;for(let o=0;o<e;o++)t.push(.39894*Math.exp(-.5*o*o/(i*i))/i);let s=[],r=[];for(let o=1;o<e;o+=2){let a=t[o],l=o+1<e?t[o+1]:0,c=a+l;s.push((o*a+(o+1)*l)/c),r.push(c)}return new It({defines:{KERNEL_PAIRS:s.length},uniforms:{colorTexture:{value:null},invSize:{value:new ce(.5,.5)},direction:{value:new ce(.5,.5)},centerWeight:{value:t[0]},gaussianOffsets:{value:s},gaussianWeights:{value:r}},vertexShader:`

				varying vec2 vUv;

				void main() {

					vUv = uv;
					gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );

				}`,fragmentShader:`

				#include <common>

				varying vec2 vUv;

				uniform sampler2D colorTexture;
				uniform vec2 invSize;
				uniform vec2 direction;
				uniform float centerWeight;
				uniform float gaussianOffsets[KERNEL_PAIRS];
				uniform float gaussianWeights[KERNEL_PAIRS];

				void main() {

					vec3 diffuseSum = texture2D( colorTexture, vUv ).rgb * centerWeight;

					for ( int i = 0; i < KERNEL_PAIRS; i ++ ) {

						vec2 uvOffset = direction * invSize * gaussianOffsets[ i ];
						vec3 sample1 = texture2D( colorTexture, vUv + uvOffset ).rgb;
						vec3 sample2 = texture2D( colorTexture, vUv - uvOffset ).rgb;
						diffuseSum += ( sample1 + sample2 ) * gaussianWeights[ i ];

					}

					gl_FragColor = vec4( diffuseSum, 1.0 );

				}`})}_getCompositeMaterial(e){return new It({defines:{NUM_MIPS:e},uniforms:{blurTexture1:{value:null},blurTexture2:{value:null},blurTexture3:{value:null},blurTexture4:{value:null},blurTexture5:{value:null},bloomStrength:{value:1},bloomFactors:{value:null},bloomTintColors:{value:null},bloomRadius:{value:0}},vertexShader:`

				varying vec2 vUv;

				void main() {

					vUv = uv;
					gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );

				}`,fragmentShader:`

				varying vec2 vUv;

				uniform sampler2D blurTexture1;
				uniform sampler2D blurTexture2;
				uniform sampler2D blurTexture3;
				uniform sampler2D blurTexture4;
				uniform sampler2D blurTexture5;
				uniform float bloomStrength;
				uniform float bloomRadius;
				uniform float bloomFactors[NUM_MIPS];
				uniform vec3 bloomTintColors[NUM_MIPS];

				float lerpBloomFactor( const in float factor ) {

					float mirrorFactor = 1.2 - factor;
					return mix( factor, mirrorFactor, bloomRadius );

				}

				void main() {

					// 3.0 for backwards compatibility with previous alpha-based intensity
					vec3 bloom = 3.0 * bloomStrength * (
						lerpBloomFactor( bloomFactors[ 0 ] ) * bloomTintColors[ 0 ] * texture2D( blurTexture1, vUv ).rgb +
						lerpBloomFactor( bloomFactors[ 1 ] ) * bloomTintColors[ 1 ] * texture2D( blurTexture2, vUv ).rgb +
						lerpBloomFactor( bloomFactors[ 2 ] ) * bloomTintColors[ 2 ] * texture2D( blurTexture3, vUv ).rgb +
						lerpBloomFactor( bloomFactors[ 3 ] ) * bloomTintColors[ 3 ] * texture2D( blurTexture4, vUv ).rgb +
						lerpBloomFactor( bloomFactors[ 4 ] ) * bloomTintColors[ 4 ] * texture2D( blurTexture5, vUv ).rgb
					);

					float bloomAlpha = max( bloom.r, max( bloom.g, bloom.b ) );
					gl_FragColor = vec4( bloom, bloomAlpha );

				}`})}};kr.BlurDirectionX=new ce(1,0);kr.BlurDirectionY=new ce(0,1);var Ko={name:"OutputShader",uniforms:{tDiffuse:{value:null},toneMappingExposure:{value:1}},vertexShader:`
		precision highp float;

		uniform mat4 modelViewMatrix;
		uniform mat4 projectionMatrix;

		attribute vec3 position;
		attribute vec2 uv;

		varying vec2 vUv;

		void main() {

			vUv = uv;
			gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );

		}`,fragmentShader:`

		precision highp float;

		uniform sampler2D tDiffuse;

		#include <tonemapping_pars_fragment>
		#include <colorspace_pars_fragment>

		varying vec2 vUv;

		void main() {

			gl_FragColor = texture2D( tDiffuse, vUv );

			// tone mapping

			#ifdef LINEAR_TONE_MAPPING

				gl_FragColor.rgb = LinearToneMapping( gl_FragColor.rgb );

			#elif defined( REINHARD_TONE_MAPPING )

				gl_FragColor.rgb = ReinhardToneMapping( gl_FragColor.rgb );

			#elif defined( CINEON_TONE_MAPPING )

				gl_FragColor.rgb = CineonToneMapping( gl_FragColor.rgb );

			#elif defined( ACES_FILMIC_TONE_MAPPING )

				gl_FragColor.rgb = ACESFilmicToneMapping( gl_FragColor.rgb );

			#elif defined( AGX_TONE_MAPPING )

				gl_FragColor.rgb = AgXToneMapping( gl_FragColor.rgb );

			#elif defined( NEUTRAL_TONE_MAPPING )

				gl_FragColor.rgb = NeutralToneMapping( gl_FragColor.rgb );

			#elif defined( CUSTOM_TONE_MAPPING )

				gl_FragColor.rgb = CustomToneMapping( gl_FragColor.rgb );

			#endif

			// color space

			#ifdef SRGB_TRANSFER

				gl_FragColor = sRGBTransferOETF( gl_FragColor );

			#endif

		}`};var Mc=class extends Kn{constructor(){super(),this.isOutputPass=!0,this.uniforms=Ki.clone(Ko.uniforms),this.material=new Pr({name:Ko.name,uniforms:this.uniforms,vertexShader:Ko.vertexShader,fragmentShader:Ko.fragmentShader}),this._fsQuad=new Ms(this.material),this._outputColorSpace=null,this._toneMapping=null}render(e,t,i){this.uniforms.tDiffuse.value=i.texture,this.uniforms.toneMappingExposure.value=e.toneMappingExposure,(this._outputColorSpace!==e.outputColorSpace||this._toneMapping!==e.toneMapping)&&(this._outputColorSpace=e.outputColorSpace,this._toneMapping=e.toneMapping,this.material.defines={},ht.getTransfer(this._outputColorSpace)===vt&&(this.material.defines.SRGB_TRANSFER=""),this._toneMapping===Do?this.material.defines.LINEAR_TONE_MAPPING="":this._toneMapping===Fo?this.material.defines.REINHARD_TONE_MAPPING="":this._toneMapping===Uo?this.material.defines.CINEON_TONE_MAPPING="":this._toneMapping===Oo?this.material.defines.ACES_FILMIC_TONE_MAPPING="":this._toneMapping===ko?this.material.defines.AGX_TONE_MAPPING="":this._toneMapping===Ks?this.material.defines.NEUTRAL_TONE_MAPPING="":this._toneMapping===Bo&&(this.material.defines.CUSTOM_TONE_MAPPING=""),this.material.needsUpdate=!0),this.renderToScreen===!0?(e.setRenderTarget(null),this._fsQuad.render(e)):(e.setRenderTarget(t),this.clear&&e.clear(e.autoClearColor,e.autoClearDepth,e.autoClearStencil),this._fsQuad.render(e))}dispose(){this.material.dispose(),this._fsQuad.dispose()}};function Tp(n,{bloom:e=!0}={}){let t=new pc({canvas:n,antialias:!0,alpha:!1,powerPreference:"high-performance"}),i=Math.min(window.devicePixelRatio||1,2);t.setPixelRatio(i),t.toneMapping=Ks,t.toneMappingExposure=1,t.outputColorSpace=Vt,t.shadowMap.enabled=!0,t.shadowMap.type=Zs,t.setClearColor(328707,1);let s=new _c(t);s.setPixelRatio(i);let r=new yc(new un,new St);s.addPass(r);let o=new kr(new ce(256,256),.22,.25,2.6);s.addPass(o),s.addPass(new Mc);let a={renderer:t,composer:s,bloomPass:o,bloom:e,setSize(l,c){t.setSize(l,c,!1),s.setSize(l,c),o.resolution.set(l*.5,c*.5)},render(l,c,h=!0){a.bloom&&h?(r.scene=l,r.camera=c,s.render()):t.render(l,c)}};return a}function Ap(n=!1){let e=document.createElement("canvas");e.width=e.height=128;let t=e.getContext("2d");if(n){let s=t.createRadialGradient(64,64,0,64,64,64);s.addColorStop(0,"rgba(255,255,255,1)"),s.addColorStop(.55,"rgba(255,255,255,1)"),s.addColorStop(1,"rgba(255,255,255,0)"),t.fillStyle=s,t.fillRect(0,0,128,128)}else{let s=t.createLinearGradient(0,0,128,0);s.addColorStop(0,"rgba(255,255,255,0)"),s.addColorStop(.14,"rgba(255,255,255,1)"),s.addColorStop(.86,"rgba(255,255,255,1)"),s.addColorStop(1,"rgba(255,255,255,0)"),t.fillStyle=s,t.fillRect(0,0,128,128);let r=t.createLinearGradient(0,0,0,128);r.addColorStop(0,"rgba(0,0,0,1)"),r.addColorStop(.1,"rgba(0,0,0,0)"),r.addColorStop(.9,"rgba(0,0,0,0)"),r.addColorStop(1,"rgba(0,0,0,1)"),t.globalCompositeOperation="destination-out",t.fillStyle=r,t.fillRect(0,0,128,128)}let i=new Yn(e);return i.colorSpace=Vt,i}function nr(n,e,t,i,s,r,o,a=[0,0,0]){let l=new me(new Ri(t,i),new En({color:new Ne(s).multiplyScalar(r),map:e,transparent:!0,side:wn,depthWrite:!1,toneMapped:!1}));return l.position.set(...o),l.lookAt(...a),n.add(l),l}function Rp({warm:n=1,room:e=2697258,roomI:t=1,spots:i=1,front:s=0}={}){let r=new un,o=Ap(!1),a=Ap(!0),l=new Ys(50,48,24),c=[],h=l.getAttribute("position"),d=new Ne(e).multiplyScalar(t);for(let p=0;p<h.count;p++){let v=h.getY(p)/50,g=h.getZ(p)/50,m=Math.max(0,g)*Math.max(0,1-Math.abs(v-.3)*1.6),_=(.22+1.7*Math.pow(Math.max(0,v),2))*(1-(s>0?0:.92)*m)*(v<-.05?.25:1),T=d.clone().multiplyScalar(_);c.push(T.r,T.g,T.b)}l.setAttribute("color",new ze(c,3)),r.add(new me(l,new En({vertexColors:!0,side:Wt,toneMapped:!1})));let u=new Ne(1,.95*n+(1-n),.88*n+(1-n));for(let p of[-14,-6,6,14])nr(r,o,5,26,u,4.4,[p,24,-2]);return nr(r,o,4,26,u,8,[-20,6,2]),nr(r,o,3.2,22,14213887,6,[19,5,-5]),nr(r,o,20,3,16767400,3.5,[0,9,-22]),s>0&&(nr(r,o,34,15,u,s,[0,7,24]),nr(r,o,14,8,u,s*.8,[0,16,18])),[[-9,20,8],[9,21,6],[-14,15,-9],[13,17,-10],[0,22,11],[-4,16,-16],[5,15,-17],[-17,11,4],[17,12,1],[-7,25,-2],[7,24,-1],[0,13,-20],[-12,22,-3],[12,22,3]].forEach((p,v)=>{let g=v%3===0?16774111:v%3===1?16777215:15265791;nr(r,a,1.1,1.1,g,60*i,p)}),{scene:r,dispose:()=>{o.dispose(),a.dispose()}}}function Jy(n,e){let{scene:t,dispose:i}=Rp(e),s=new ys(e.size||256,{type:Qt,generateMipmaps:!0,minFilter:ui,magFilter:Xt}),r=new Ji(.1,100,s),o=n.toneMapping;return n.toneMapping=jn,r.update(n,t),n.toneMapping=o,t.traverse(a=>{a.geometry&&a.geometry.dispose(),a.material&&a.material.dispose()}),i(),s.texture}function Cp(n,e={}){let t=Jy(n,{...e,front:1.15}),{scene:i,dispose:s}=Rp(e),r=new ys(e.size||256,{type:Qt,generateMipmaps:!0,minFilter:ui,magFilter:Xt}),o=new Ji(.1,100,r),a=n.toneMapping;n.toneMapping=jn,o.update(n,i),n.toneMapping=a;let l=new Ur(n),c=l.fromScene(i,.02).texture;return l.dispose(),i.traverse(h=>{h.geometry&&h.geometry.dispose(),h.material&&h.material.dispose()}),s(),{cube:r.texture,cubeColor:t,metal:c}}var gu=null;function Qo(n,e=.6){if(!gu){let i=document.createElement("canvas");i.width=i.height=256;let s=i.getContext("2d"),r=s.createRadialGradient(128,128,0,128,128,128);r.addColorStop(0,"rgba(0,0,0,0.9)"),r.addColorStop(.35,"rgba(0,0,0,0.55)"),r.addColorStop(.7,"rgba(0,0,0,0.15)"),r.addColorStop(1,"rgba(0,0,0,0)"),s.fillStyle=r,s.fillRect(0,0,256,256),gu=new Yn(i)}let t=new me(new Ri(1,1),new En({map:gu,transparent:!0,opacity:e,depthWrite:!1}));return t.rotation.x=-Math.PI/2,t.scale.set(n*2,n*2,1),t.renderOrder=-1,t}function Qi(n,e=4,t=512,i=null){let s=document.createElement("canvas");s.width=i?512:e,s.height=t;let r=s.getContext("2d"),o=r.createLinearGradient(0,0,0,t);if(n.forEach(([l,c])=>o.addColorStop(l,c)),r.fillStyle=o,r.fillRect(0,0,s.width,t),i)for(let l of i){let c=r.createRadialGradient(l.x*s.width,l.y*t,0,l.x*s.width,l.y*t,l.r*t);c.addColorStop(0,l.color),c.addColorStop(1,"rgba(0,0,0,0)"),r.fillStyle=c,r.fillRect(0,0,s.width,t)}let a=new Yn(s);return a.colorSpace=Vt,a}function R(n,e={},...t){let i=document.createElement(n);for(let s in e){let r=e[s];s==="class"?i.className=r:s==="style"&&typeof r=="object"?Object.assign(i.style,r):s.startsWith("on")&&typeof r=="function"?i.addEventListener(s.slice(2).toLowerCase(),r):s==="html"?i.innerHTML=r:r!==!1&&r!=null&&i.setAttribute(s,r)}for(let s of t.flat())s!=null&&s!==!1&&i.append(s.nodeType?s:document.createTextNode(String(s)));return i}function Lt(n,e,t=!1){let i=R("div",{class:"toast"+(t?" warn":"")},e);n.append(i),setTimeout(()=>i.remove(),1700)}var Pp=["\u4E0B\u77FF","\u5F00\u77F3","\u8BBE\u8BA1","\u523B\u9762","\u629B\u5149","\u9576\u5D4C","\u9274\u5B9A"],es=["\u9009\u6599","\u5207\u77F3","\u53D6\u6599","\u6210\u578B","\u629B\u5149","\u9274\u5B9A"];function $y(n,e=Pp){let t=R("div",{class:"steps"});return e.forEach((i,s)=>{s&&t.append(R("span",{class:"dot"})),t.append(R("span",{class:"s"+(s===n?" on":s<n?" done":"")},i))}),t}function mn(n){return Math.round(n).toLocaleString("en-US")}function qt(n,e,t=Pp){let i=R("div",{class:"money"},R("b",{},mn(n.store.state.money)),"\u91D1"),s=R("div",{class:"topbar"},e>=0?$y(e,t):R("span"),i);return n.ui.append(s),{bar:s,setMoney:r=>{i.firstChild.textContent=mn(r)}}}function xu(n,{title:e,text:t,input:i=null,ok:s="\u786E\u5B9A",cancel:r=null,onOk:o,onCancel:a,closeOnMask:l=!1}){let c=i?R("input",{value:i.value||"",maxlength:i.max||4,placeholder:i.placeholder||""}):null,h=R("div",{class:"modal-mask"}),d=()=>h.remove(),u=R("div",{class:"modal",onclick:f=>f.stopPropagation()},R("h3",{},e),t?R("p",{},t):null,c,R("div",{class:"acts"},r?R("button",{class:"btn",onclick:()=>{d(),a&&a()}},r):null,R("button",{class:"btn primary",onclick:()=>{d(),o&&o(c?c.value:void 0)}},s)));return l&&h.addEventListener("click",d),h.append(u),n.append(h),c&&setTimeout(()=>c.focus(),50),d}var dt=n=>new Promise(e=>setTimeout(e,n)),An={inOut:n=>n<.5?4*n*n*n:1-Math.pow(-2*n+2,3)/2,out:n=>1-Math.pow(1-n,3),in:n=>n*n*n,outBack:n=>1+2.70158*Math.pow(n-1,3)+1.70158*Math.pow(n-1,2),linear:n=>n},Qn=(n,e,t)=>Math.max(e,Math.min(t,n));var ea=new Set;function Dn(n,e,t=An.inOut){return new Promise(i=>{let s={t:0,dur:n,fn:e,easing:t,resolve:i};ea.add(s),e(0)})}function Ip(n){for(let e of[...ea]){e.t+=n;let t=Math.min(1,e.t/e.dur);e.fn(e.easing(t)),t>=1&&(ea.delete(e),e.resolve())}}function Lp(){for(let n of ea)n.resolve();ea.clear()}var Fn=[{id:0,seal:"\u6B8B",name:"\u6B8B\u54C1",low:!0},{id:1,seal:"\u6B21",name:"\u6B21\u54C1",low:!0},{id:2,seal:"\u826F",name:"\u826F\u54C1"},{id:3,seal:"\u73CD",name:"\u73CD\u54C1"},{id:4,seal:"\u81FB",name:"\u81FB\u54C1"}];var bu={};bd(bu,{buzz:()=>wt,cave:()=>Mu,isEnabled:()=>ta,lap:()=>gn,rub:()=>Jt,setEnabled:()=>vu,sfx:()=>Me,stopLoops:()=>Ec,unlock:()=>Sc});var mt=null,vi=null,Hr=null,bc=!0;function Sc(){if(mt){mt.state==="suspended"&&mt.resume();return}let n=window.AudioContext||window.webkitAudioContext;if(!n)return;mt=new n,vi=mt.createGain(),vi.gain.value=bc?.8:0;let e=mt.createDynamicsCompressor();vi.connect(e),e.connect(mt.destination);let t=mt.sampleRate*2;Hr=mt.createBuffer(1,t,mt.sampleRate);let i=Hr.getChannelData(0),s=0;for(let r=0;r<t;r++){let o=Math.random()*2-1;s=(s+.02*o)/1.02,i[r]=o*.6+s*3}}function ta(){return bc}function vu(n){bc=n,vi&&(vi.gain.value=n?.8:0)}var _u=()=>mt&&bc;function Vn(n,{type:e="bandpass",freq:t=1e3,q:i=1,gain:s=.3,attack:r=.005,release:o=null,f2:a=null,when:l=0}={}){if(!_u())return;let c=mt.currentTime+l,h=mt.createBufferSource();h.buffer=Hr,h.loop=!0;let d=mt.createBiquadFilter();d.type=e,d.frequency.setValueAtTime(t,c),d.Q.value=i,a&&d.frequency.exponentialRampToValueAtTime(a,c+n);let u=mt.createGain();u.gain.setValueAtTime(1e-4,c),u.gain.exponentialRampToValueAtTime(s,c+r),u.gain.exponentialRampToValueAtTime(1e-4,c+(o??n)),h.connect(d),d.connect(u),u.connect(vi),h.start(c,Math.random()),h.stop(c+(o??n)+.05)}function Yt(n,e,{type:t="sine",gain:i=.2,attack:s=.005,f2:r=null,when:o=0}={}){if(!_u())return;let a=mt.currentTime+o,l=mt.createOscillator();l.type=t,l.frequency.setValueAtTime(n,a),r&&l.frequency.exponentialRampToValueAtTime(r,a+e);let c=mt.createGain();c.gain.setValueAtTime(1e-4,a),c.gain.exponentialRampToValueAtTime(i,a+s),c.gain.exponentialRampToValueAtTime(1e-4,a+e),l.connect(c),c.connect(vi),l.start(a),l.stop(a+e+.05)}var zr={};function yu(n,e){return _u()?(zr[n]||(zr[n]=e()),zr[n]):null}function Ec(){for(let n in zr)try{zr[n].stop()}catch{}zr={}}function gn(n,e=0){let t=yu("lap",()=>{let i=mt.createOscillator();i.type="sawtooth",i.frequency.value=96;let s=mt.createBiquadFilter();s.type="lowpass",s.frequency.value=260;let r=mt.createGain();r.gain.value=0;let o=mt.createBufferSource();o.buffer=Hr,o.loop=!0;let a=mt.createBiquadFilter();a.type="bandpass",a.frequency.value=3200,a.Q.value=.9;let l=mt.createGain();return l.gain.value=0,i.connect(s),s.connect(r),r.connect(vi),o.connect(a),a.connect(l),l.connect(vi),i.start(),o.start(),{g:r,g2:l,f:a,stop:()=>{i.stop(),o.stop()}}});t&&(t.g.gain.setTargetAtTime(.05*n,mt.currentTime,.1),t.g2.gain.setTargetAtTime(.16*e,mt.currentTime,.04),t.f.frequency.setTargetAtTime(2400+2200*e,mt.currentTime,.06))}function Jt(n,e=1){let t=yu("rub",()=>{let i=mt.createBufferSource();i.buffer=Hr,i.loop=!0;let s=mt.createBiquadFilter();s.type="bandpass",s.frequency.value=1200,s.Q.value=1.2;let r=mt.createGain();return r.gain.value=0,i.connect(s),s.connect(r),r.connect(vi),i.start(),{g:r,f:s,stop:()=>i.stop()}});t&&(t.g.gain.setTargetAtTime(.2*n,mt.currentTime,.04),t.f.frequency.setTargetAtTime(700+1800*e,mt.currentTime,.06))}function Mu(n){let e=yu("cave",()=>{let t=mt.createBufferSource();t.buffer=Hr,t.loop=!0;let i=mt.createBiquadFilter();i.type="lowpass",i.frequency.value=160;let s=mt.createGain();return s.gain.value=0,t.connect(i),i.connect(s),s.connect(vi),t.start(),{g:s,stop:()=>t.stop()}});e&&e.g.gain.setTargetAtTime(.18*n,mt.currentTime,.5)}var Me={click(){Yt(1320,.05,{type:"triangle",gain:.04}),Vn(.03,{freq:3500,q:2,gain:.03})},pick(){Yt(70+Math.random()*30,.22,{gain:.32,f2:40}),Vn(.18,{type:"lowpass",freq:2600,f2:400,gain:.35,attack:.002}),Vn(.05,{type:"highpass",freq:4e3,gain:.12,attack:.001});for(let n=0;n<4;n++)Vn(.04,{freq:1500+Math.random()*3e3,q:5,gain:.06,when:.08+Math.random()*.35})},tink(){let n=2200+Math.random()*600;Yt(n,.5,{gain:.08,attack:.001}),Yt(n*2.71,.25,{gain:.03,attack:.001}),Vn(.03,{type:"highpass",freq:5e3,gain:.1})},chisel(){Yt(160,.08,{type:"square",gain:.05,f2:90}),Vn(.12,{type:"bandpass",freq:2200,q:1.5,gain:.3,attack:.001,f2:900});for(let n=0;n<3;n++)Vn(.03,{freq:2500+Math.random()*2500,q:6,gain:.07,when:.05+Math.random()*.25})},crack(){Vn(.16,{type:"highpass",freq:1800,gain:.3}),Yt(64,.4,{gain:.22,f2:40})},pop(){Yt(420,.12,{gain:.12,f2:900}),Vn(.1,{type:"lowpass",freq:1200,gain:.15})},crumble(){for(let n=0;n<9;n++)Vn(.06,{type:"bandpass",freq:600+Math.random()*1800,q:1.5,gain:.12,when:n*.045+Math.random()*.03});Yt(90,.4,{gain:.12,f2:50})},drip(){Yt(1400+Math.random()*600,.12,{gain:.035,f2:700,attack:.002})},meet(){[1,1.5,2].forEach((n,e)=>Yt(1760*n,.6-e*.12,{gain:.04-e*.01,attack:.002,when:e*.04}))},over(){Yt(220,.3,{type:"triangle",gain:.08,f2:140})},prong(){Yt(3100+Math.random()*300,.18,{gain:.06,attack:.001}),Vn(.05,{type:"highpass",freq:3e3,gain:.14}),Yt(220,.06,{type:"square",gain:.03})},drop(){Yt(2600,.8,{gain:.05,attack:.001}),Yt(4100,.5,{gain:.02,attack:.001}),Vn(.04,{type:"highpass",freq:4e3,gain:.08})},stamp(){Yt(90,.22,{gain:.4,f2:50}),Vn(.08,{type:"lowpass",freq:1500,gain:.3})},coin(){Yt(1900,.15,{gain:.06}),Yt(2850,.32,{gain:.05,when:.06})},sparkle(){for(let n=0;n<6;n++)Yt(2400+Math.random()*3600,.5+Math.random()*.6,{gain:.018,attack:.002,when:n*.06+Math.random()*.05})},reveal(){[523.25,659.25,783.99,1046.5].forEach((n,e)=>Yt(n,2.6-e*.3,{gain:.06,attack:.01,when:e*.09}));for(let n=0;n<10;n++)Yt(2e3+Math.random()*4e3,.9,{gain:.012,attack:.002,when:.4+n*.08})},whoosh(){Vn(.5,{type:"bandpass",freq:400,f2:1800,q:.7,gain:.12,attack:.15})}};function wt(n=12){try{navigator.vibrate&&navigator.vibrate(n)}catch{}}var wu={};bd(wu,{load:()=>Su,packPlanes:()=>na,reset:()=>Zy,save:()=>Dp,state:()=>ts,unpackPlanes:()=>Eu});var Np="baoshi.demo.v1",ts={money:3e3,shopName:"",trips:0,haul:[],pieces:[]};function Su(){try{let n=JSON.parse(localStorage.getItem(Np)||"null");n&&n.v===1&&Object.assign(ts,n.data)}catch{}}function Dp(){try{localStorage.setItem(Np,JSON.stringify({v:1,data:ts}))}catch{}}function Zy(){ts.money=3e3,ts.shopName="",ts.trips=0,ts.haul=[],ts.pieces=[],ts.seeded=!1,Dp()}function na(n){return n.map(e=>[+e.n.x.toFixed(4),+e.n.y.toFixed(4),+e.n.z.toFixed(4),+e.d.toFixed(4),e.tier||""])}function Eu(n,e){return n.map(([t,i,s,r,o])=>({n:new e(t,i,s).normalize(),d:r,tier:o}))}function wc(n,e,t,i=null){let s=document.createElement("canvas");s.width=n,s.height=e,t(s.getContext("2d"),n,e);let r=new Yn(s);return r.colorSpace=Vt,r.anisotropy=4,i&&(r.wrapS=r.wrapT=Ei,r.repeat.set(...i)),r}function Vr(n="#3b2618",e=[1,1]){return wc(512,512,(t,i,s)=>{t.fillStyle=n,t.fillRect(0,0,i,s);for(let r=0;r<140;r++){let o=Math.random()*s,a=.05+Math.random()*.12;t.strokeStyle=Math.random()<.5?`rgba(15,8,4,${a})`:`rgba(140,96,60,${a*.6})`,t.lineWidth=.5+Math.random()*2.5,t.beginPath(),t.moveTo(0,o);for(let l=0;l<=i;l+=32)t.lineTo(l,o+Math.sin(l*.012+r)*6+Math.sin(l*.05+r*3)*1.5);t.stroke()}for(let r=0;r<4;r++){let o=Math.random()*i,a=Math.random()*s,l=t.createRadialGradient(o,a,0,o,a,18+Math.random()*14);l.addColorStop(0,"rgba(20,10,4,0.7)"),l.addColorStop(1,"rgba(20,10,4,0)"),t.fillStyle=l,t.beginPath(),t.ellipse(o,a,40,14,0,0,Math.PI*2),t.fill()}},e)}function Gr(n="#16090d",e=[1,1]){return wc(256,256,(t,i,s)=>{t.fillStyle=n,t.fillRect(0,0,i,s);let r=t.getImageData(0,0,i,s);for(let o=0;o<r.data.length;o+=4){let a=(Math.random()-.5)*14;r.data[o]=Math.max(0,r.data[o]+a),r.data[o+1]=Math.max(0,r.data[o+1]+a*.8),r.data[o+2]=Math.max(0,r.data[o+2]+a*.8)}t.putImageData(r,0,0)},e)}function Fp(n="#2b1c14",e=[2,2]){return wc(512,512,(t,i,s)=>{t.fillStyle=n,t.fillRect(0,0,i,s);for(let r=0;r<2600;r++){let o=Math.random()*i,a=Math.random()*s,l=2+Math.random()*7;t.strokeStyle=`rgba(0,0,0,${.06+Math.random()*.08})`,t.lineWidth=.8,t.beginPath(),t.arc(o,a,l,0,Math.PI*2),t.stroke()}for(let r=0;r<30;r++){let o=Math.random()*i,a=Math.random()*s,l=t.createRadialGradient(o,a,0,o,a,60);l.addColorStop(0,"rgba(120,85,60,0.12)"),l.addColorStop(1,"rgba(120,85,60,0)"),t.fillStyle=l,t.fillRect(o-60,a-60,120,120)}},e)}function Up(n="steel"){return wc(1024,1024,(e,t,i)=>{let s=t/2,r=i/2,o=n==="steel"?[92,96,104]:n==="copper"?[150,92,62]:[70,74,82];e.fillStyle=`rgb(${o.join(",")})`,e.fillRect(0,0,t,i);for(let a=20;a<t/2;a+=1.3){let l=(Math.random()-.5)*30;e.strokeStyle=`rgba(${o[0]+l},${o[1]+l},${o[2]+l},0.55)`,e.lineWidth=1,e.beginPath(),e.arc(s,r,a,0,Math.PI*2),e.stroke()}for(let a=0;a<9e3;a++){let l=Math.random()*Math.PI*2,c=30+Math.random()*(t/2-30);e.fillStyle=`rgba(${Math.random()<.5?"30,30,34":"210,214,222"},${Math.random()*.35})`,e.fillRect(s+Math.cos(l)*c,r+Math.sin(l)*c,1.5,1.5)}for(let a=0;a<5;a++){let l=Math.random()*Math.PI*2,c=120+Math.random()*300,h=e.createRadialGradient(s+Math.cos(l)*c,r+Math.sin(l)*c,0,s+Math.cos(l)*c,r+Math.sin(l)*c,60);h.addColorStop(0,"rgba(20,18,16,0.35)"),h.addColorStop(1,"rgba(20,18,16,0)"),e.fillStyle=h,e.fillRect(0,0,t,i)}e.fillStyle="#222",e.beginPath(),e.arc(s,r,26,0,Math.PI*2),e.fill()})}var Tu=1e-6;function Au(n,e,t="",i={}){return{n:n.clone().normalize(),d:e/n.length(),tier:t,...i}}function Wr(n,e,t,i=new M,s=""){let r=new M().subVectors(e,n).cross(new M().subVectors(t,n)).normalize(),o=r.dot(n);return r.dot(i)>o&&(r.negate(),o=-o),{n:r,d:o,tier:s}}function Nt(n,e=4){let t=e,s=[[[-t,-t,-t],[-t,-t,t],[-t,t,t],[-t,t,-t]],[[t,-t,-t],[t,t,-t],[t,t,t],[t,-t,t]],[[-t,-t,-t],[t,-t,-t],[t,-t,t],[-t,-t,t]],[[-t,t,-t],[-t,t,t],[t,t,t],[t,t,-t]],[[-t,-t,-t],[-t,t,-t],[t,t,-t],[t,-t,-t]],[[-t,-t,t],[t,-t,t],[t,t,t],[-t,t,t]]].map(r=>({pid:-1,verts:r.map(o=>new M(...o))}));return n.forEach((r,o)=>{s=jy(s,r,o)}),s=s.filter(r=>r.pid>=0&&r.verts.length>=3),{faces:s,planes:n}}function jy(n,e,t){let i=[],s=[];for(let o of n){let a=o.verts,l=[];for(let c=0;c<a.length;c++){let h=a[c],d=a[(c+1)%a.length],u=e.n.dot(h)-e.d,f=e.n.dot(d)-e.d,p=u<=Tu,v=f<=Tu;if(p&&l.push(h),p!==v){let g=u/(u-f),m=h.clone().lerp(d,g);l.push(m),s.push(m)}else p&&Math.abs(u)<=Tu&&s.push(h)}l.length>=3&&i.push({pid:o.pid,verts:Op(l)})}let r=Op(s);if(r.length>=3){let o=new M;r.forEach(h=>o.add(h)),o.multiplyScalar(1/r.length);let a=new M().subVectors(r[0],o).normalize(),l=new M().crossVectors(e.n,a).normalize();r.sort((h,d)=>{let u=Math.atan2(l.dot(new M().subVectors(h,o)),a.dot(new M().subVectors(h,o))),f=Math.atan2(l.dot(new M().subVectors(d,o)),a.dot(new M().subVectors(d,o)));return u-f}),new M().subVectors(r[1],r[0]).cross(new M().subVectors(r[2],r[0])).dot(e.n)<0&&r.reverse(),i.push({pid:t,verts:r})}return i.map(o=>({pid:o.pid,verts:o.verts}))}function Op(n){let e=[];for(let t of n)e.some(i=>i.distanceToSquared(t)<1e-10)||e.push(t);if(e.length>3){let t=[];for(let i=0;i<e.length;i++){let s=e[(i+e.length-1)%e.length],r=e[i],o=e[(i+1)%e.length];new M().subVectors(r,s).cross(new M().subVectors(o,r)).lengthSq()>1e-12&&t.push(r)}if(t.length>=3)return t}return e}function ei(n){let e=0;for(let t of n.faces){let i=t.verts[0];for(let s=1;s<t.verts.length-1;s++)e+=i.dot(new M().crossVectors(t.verts[s],t.verts[s+1]))/6}return Math.abs(e)}function Gn(n){let e=[];for(let t of n.faces)for(let i of t.verts)e.some(s=>s.distanceToSquared(i)<1e-9)||e.push(i);return e}function Bp(n){let e=[],t=[],i=[],s=[],r=[];for(let a of n.faces){let l=n.planes[a.pid].n,c=a.verts[0];for(let h=1;h<a.verts.length-1;h++){let d=a.verts[h],u=a.verts[h+1];e.push(c.x,c.y,c.z,d.x,d.y,d.z,u.x,u.y,u.z);for(let g=0;g<3;g++)t.push(l.x,l.y,l.z),i.push(a.pid);s.push(1,0,0,0,1,0,0,0,1);let f=1,p=h===a.verts.length-2?1:0,v=h===1?1:0;for(let g=0;g<3;g++)r.push(f,p,v)}}let o=new ut;return o.setAttribute("position",new ze(e,3)),o.setAttribute("normal",new ze(t,3)),o.setAttribute("fid",new ze(i,1)),o.setAttribute("bary",new ze(s,3)),o.setAttribute("emask",new ze(r,3)),o.computeBoundingSphere(),o.computeBoundingBox(),o}function kp(n){let e=[],t=new Set,i=r=>`${r.x.toFixed(4)},${r.y.toFixed(4)},${r.z.toFixed(4)}`;for(let r of n.faces)for(let o=0;o<r.verts.length;o++){let a=r.verts[o],l=r.verts[(o+1)%r.verts.length],c=i(a),h=i(l),d=c<h?c+"|"+h:h+"|"+c;t.has(d)||(t.add(d),e.push(a.x,a.y,a.z,l.x,l.y,l.z))}let s=new ut;return s.setAttribute("position",new ze(e,3)),s}function Un(n,e){let t=new Ye().getNormalMatrix(e);return n.map(i=>{let s=i.n.clone().multiplyScalar(i.d).applyMatrix4(e),r=i.n.clone().applyMatrix3(t).normalize();return{...i,n:r,d:r.dot(s)}})}function zp(n,e,t=new M){let i=1/0;for(let s of e){let r=s.d-s.n.dot(t);for(let o of n){let a=s.n.dot(o);a>1e-9&&(i=Math.min(i,r/a))}}return i}function ia(n,e){let t=1/0;for(let i of n)t=Math.min(t,i.d-i.n.dot(e));return t}var Dt=Math.PI/180,Qe=(n,e,t)=>new M(n,e,t),Li=(n,e,t)=>Qe(e*Math.cos(n),t,e*Math.sin(n));function Hp(n={}){let e={table:.56,crown:34.5,pavilion:40.8,girdle:.028,star:.5,lower:.78,girdleN:32,...n},t=1,i=e.girdle,s=e.crown*Dt,r=e.pavilion*Dt,o=e.table,a=i+(t-o)*Math.tan(s),l=Math.cos(22.5*Dt),c=[],h=Qe(0,0,0);for(let y=0;y<e.girdleN;y++){let A=(y+.5)/e.girdleN*Math.PI*2;c.push({...Au(Qe(Math.cos(A),0,Math.sin(A)),t),tier:"girdle"})}let d=Math.sin(r)*t+Math.cos(r)*i,u=[];for(let y=0;y<8;y++){let A=y*45*Dt,w=Qe(Math.sin(r)*Math.cos(A),-Math.cos(r),Math.sin(r)*Math.sin(A));u.push(w),c.push({n:w,d,tier:"pav_main"})}let f=t*(1-e.lower);for(let y=0;y<8;y++){let A=y*45*Dt,w=A+22.5*Dt,x=(Math.sin(r)*f*l-d)/Math.cos(r),b=Li(w,f,x),L=Li(A,t,-i),P=Li(w,t,-i),U=Li(A+45*Dt,t,-i);c.push({...Wr(b,L,P,h),tier:"pav_lower"}),c.push({...Wr(b,P,U,h),tier:"pav_lower"})}c.push({n:Qe(0,1,0),d:a,tier:"table"});let p=Math.sin(s)*t+Math.cos(s)*i;for(let y=0;y<8;y++){let A=y*45*Dt;c.push({n:Qe(Math.sin(s)*Math.cos(A),Math.cos(s),Math.sin(s)*Math.sin(A)),d:p,tier:"crown_main"})}let v=o*l,g=v+e.star*(t-v),m=(p-Math.sin(s)*g*l)/Math.cos(s),_=[],T=[];for(let y=0;y<8;y++){let A=y*45*Dt,w=A+22.5*Dt,x=Li(A,o,a),b=Li(A+45*Dt,o,a),L=Li(w,g,m);_.push({...Wr(x,b,L,h),tier:"star"});let P=Li(A,t,i),U=Li(w,t,i),k=Li(A+45*Dt,t,i);T.push({...Wr(L,P,U,h),tier:"crown_upper"}),T.push({...Wr(L,U,k,h),tier:"crown_upper"})}return c.push(..._,...T),{id:"round",name:"\u5706\u5F62\u660E\u4EAE\u5F0F",planes:c,params:e,tiers:["girdle","pav_main","pav_lower","table","crown_main","star","crown_upper"]}}function Ky(n={}){let e=Hp({table:.55,crown:35,pavilion:41.2,...n}),t=new Ce().makeScale(1,1,.74);return{...e,id:"oval",name:"\u692D\u5706\u5F62",planes:Un(e.planes,t)}}function Qy(n={}){let e={a:1,b:.72,corner:.24,girdle:.026,crown:[{ang:50,w:.09},{ang:38,w:.085},{ang:27,w:.075}],pav:[{ang:58,w:.13},{ang:49,w:.15},{ang:41,w:1}],id:"emerald",name:"\u7956\u6BCD\u7EFF\u5F62",...n},t=Math.SQRT1_2,i=[[Qe(1,0,0),e.a],[Qe(t,0,t),(e.a+e.b-e.corner)*t],[Qe(0,0,1),e.b],[Qe(-t,0,t),(e.a+e.b-e.corner)*t],[Qe(-1,0,0),e.a],[Qe(-t,0,-t),(e.a+e.b-e.corner)*t],[Qe(0,0,-1),e.b],[Qe(t,0,-t),(e.a+e.b-e.corner)*t]],s=[],r=e.girdle;for(let[c,h]of i)s.push({n:c.clone(),d:h,tier:"girdle"});let o=0,a=-r;e.pav.forEach((c,h)=>{let d=c.ang*Dt;for(let[u,f]of i){let p=Qe(Math.sin(d)*u.x,-Math.cos(d),Math.sin(d)*u.z),v=u.clone().multiplyScalar(f-o).setY(a);s.push({n:p,d:p.dot(v),tier:"pav"+(h+1)})}o+=c.w,a-=c.w*Math.tan(d)}),o=0,a=r;let l=[];return e.crown.forEach((c,h)=>{let d=c.ang*Dt;for(let[u,f]of i){let p=Qe(Math.sin(d)*u.x,Math.cos(d),Math.sin(d)*u.z),v=u.clone().multiplyScalar(f-o).setY(a);l.push({n:p,d:p.dot(v),tier:"crown"+(h+1)})}o+=c.w,a+=c.w*Math.tan(d)}),s.push({n:Qe(0,1,0),d:a,tier:"table"}),s.push(...l),{id:e.id,name:e.name,planes:s,params:e,tiers:["girdle","pav1","pav2","pav3","table","crown1","crown2","crown3"]}}function eM(n={}){return Qy(n)}function tM(n={}){let e={girdle:.024,crownAng:36,table:.7,...n},t=[],i=e.girdle,s=[Qe(1,0,0),Qe(0,0,1),Qe(-1,0,0),Qe(0,0,-1)];for(let u of s)t.push({n:u.clone(),d:1,tier:"girdle"});let r=Math.SQRT1_2;for(let u of[Qe(r,0,r),Qe(-r,0,r),Qe(-r,0,-r),Qe(r,0,-r)])t.push({n:u,d:1.36,tier:"girdle"});let o=[[64,0],[54,.16],[43,.4]],a=-i,l=0,c=64;o.forEach(([u,f],p)=>{let v=u*Dt;a-=(f-l)*Math.tan(c*Dt),l=f,c=u;for(let g of s)for(let m of[-14,14]){let _=g.clone().applyAxisAngle(Qe(0,1,0),m*Dt),T=Qe(Math.sin(v)*_.x,-Math.cos(v),Math.sin(v)*_.z),y=g.clone().multiplyScalar(1-f).setY(a+.004*p);t.push({n:T,d:T.dot(y),tier:"pav"+(p+1)})}});let h=e.crownAng*Dt,d=i+(1-e.table)*Math.tan(h);t.push({n:Qe(0,1,0),d,tier:"table"});for(let u of s){let f=Qe(Math.sin(h)*u.x,Math.cos(h),Math.sin(h)*u.z);t.push({n:f,d:f.dot(u.clone().setY(i)),tier:"crown1"});for(let p of[-30,30]){let v=u.clone().applyAxisAngle(Qe(0,1,0),p*Dt),g=(e.crownAng+6)*Dt,m=Qe(Math.sin(g)*v.x,Math.cos(g),Math.sin(g)*v.z);t.push({n:m,d:m.dot(u.clone().multiplyScalar(.98).setY(i))+.004,tier:"crown2"})}}return{id:"princess",name:"\u516C\u4E3B\u65B9",planes:t,params:e,tiers:["girdle","pav1","pav2","pav3","table","crown1","crown2"]}}var On={round:{make:Hp,name:"\u5706\u5F62\u660E\u4EAE",note:"\u706B\u5F69\u6700\u76DB",yieldHint:"\u635F\u8017\u5927"},oval:{make:Ky,name:"\u692D\u5706",note:"\u663E\u5927",yieldHint:"\u635F\u8017\u4E2D"},emerald:{make:eM,name:"\u7956\u6BCD\u7EFF",note:"\u663E\u8272\u663E\u51C0",yieldHint:"\u4FDD\u91CD\u9AD8"},princess:{make:tM,name:"\u516C\u4E3B\u65B9",note:"\u950B\u5229\u660E\u4EAE",yieldHint:"\u4FDD\u91CD\u4E2D"}},Vp={girdle:"\u8170\u68F1",pav_main:"\u4EAD\u90E8\u4E3B\u9762",pav_lower:"\u4E0B\u8170\u9762",table:"\u53F0\u9762",crown_main:"\u51A0\u90E8\u4E3B\u9762",star:"\u661F\u523B\u9762",crown_upper:"\u4E0A\u8170\u9762",pav1:"\u4EAD\u90E8\u4E00\u7EA7",pav2:"\u4EAD\u90E8\u4E8C\u7EA7",pav3:"\u4EAD\u90E8\u4E09\u7EA7",crown1:"\u51A0\u90E8\u4E00\u7EA7",crown2:"\u51A0\u90E8\u4E8C\u7EA7",crown3:"\u51A0\u90E8\u4E09\u7EA7"};function Ni(n){let e=Nt(n.planes),t=Gn(e),i=new qn().setFromPoints(t),s=i.getCenter(new M),r=new Ce().makeTranslation(-s.x,-s.y,-s.z);return{...n,planes:Un(n.planes,r),size:i.getSize(new M)}}function Xr(n,e=Math.random){let t=r=>1+(e()-.5)*r,i=[],s=(r,o,a="xtal")=>i.push({...Au(r,o),tier:a});if(n==="octahedron"){for(let r of[-1,1])for(let o of[-1,1])for(let a of[-1,1])s(Qe(r,o*1.05,a),1*t(.16));for(let[r,o,a]of[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]])s(Qe(r,o,a),.86*t(.12))}else if(n==="hexprism"){let r=1.05*t(.2);for(let o=0;o<6;o++){let a=o*60*Dt;s(Qe(Math.cos(a),0,Math.sin(a)),.62*t(.1))}s(Qe(0,1,0),r),s(Qe(0,-1,0),r*t(.2));for(let o=0;o<6;o++){let a=(o*60+30)*Dt;s(Qe(Math.cos(a)*.9,1.4,Math.sin(a)*.9),r*.98)}}else if(n==="barrel"){for(let r=0;r<6;r++){let o=r*60*Dt;s(Qe(Math.cos(o),0,Math.sin(o)),.7*t(.1))}for(let r=0;r<6;r++){let o=r*60*Dt;s(Qe(Math.cos(o),.32,Math.sin(o)),.76*t(.08)),s(Qe(Math.cos(o),-.32,Math.sin(o)),.76*t(.08))}s(Qe(0,1,0),.9*t(.15)),s(Qe(0,-1,0),.9*t(.15))}else if(n==="dodeca"){let r=[[1,1,0],[1,-1,0],[-1,1,0],[-1,-1,0],[1,0,1],[1,0,-1],[-1,0,1],[-1,0,-1],[0,1,1],[0,1,-1],[0,-1,1],[0,-1,-1]];for(let[o,a,l]of r)s(Qe(o,a,l),.9*t(.12))}else if(n==="quartz"){for(let r=0;r<6;r++){let o=r*60*Dt;s(Qe(Math.cos(o),0,Math.sin(o)),.55*t(.14))}for(let r=0;r<6;r++){let o=r*60*Dt;s(Qe(Math.cos(o),.75,Math.sin(o)),.85*(r%2?1.04:.98)*t(.06))}s(Qe((e()-.5)*.4,-1,(e()-.5)*.4),.9*t(.2))}else for(let r=0;r<14;r++){let o=Qe(e()-.5,e()-.5,e()-.5).normalize();s(o,.8*t(.3))}return i}var Tt={amethyst:{name:"\u7D2B\u6C34\u6676",envI:1.1,ior:1.544,disp:.013,tint:[.62,.3,.78],density:2.65,hardness:7,tough:.6,habit:"quartz",price:60,rarity:1,matrix:"geode",note:"\u77F3\u82F1\u5BB6\u65CF\uFF0C\u989C\u8272\u8D8A\u6D53\u8D8A\u8D35",rough:[.42,.3,.5]},aquamarine:{name:"\u6D77\u84DD\u5B9D",envI:1,ior:1.577,disp:.014,tint:[.62,.84,.95],density:2.72,hardness:7.5,tough:.55,habit:"hexprism",price:120,rarity:1,matrix:"pegmatite",note:"\u6D77\u6C34\u822C\u7684\u84DD\uFF0C\u5E72\u51C0\u901A\u900F",rough:[.55,.7,.74]},emerald:{name:"\u7956\u6BCD\u7EFF",envI:1.15,ior:1.577,disp:.014,tint:[.1,.62,.36],density:2.72,hardness:7.5,tough:.25,habit:"hexprism",price:900,rarity:3,matrix:"schist",note:'"\u82B1\u56ED"\u822C\u7684\u5305\u4F53\u662F\u5B83\u7684\u8EAB\u4EFD\u8BC1\uFF0C\u6015\u6572',rough:[.2,.45,.28]},ruby:{name:"\u7EA2\u5B9D\u77F3",envI:1.1,ior:1.77,disp:.018,tint:[.9,.06,.16],density:4,hardness:9,tough:.8,habit:"barrel",price:1400,rarity:3,matrix:"marble",note:"\u9E3D\u8840\u7EA2\u8005\uFF0C\u4EF7\u6BD4\u94BB\u77F3",rough:[.55,.16,.2]},sapphire:{name:"\u84DD\u5B9D\u77F3",envI:1.1,ior:1.77,disp:.018,tint:[.16,.3,.92],density:4,hardness:9,tough:.8,habit:"barrel",price:1100,rarity:3,matrix:"marble",note:"\u77E2\u8F66\u83CA\u84DD\u662F\u6781\u54C1",rough:[.2,.26,.5]},demantoid:{name:"\u7FE0\u69B4\u77F3",envI:1,ior:1.888,disp:.057,tint:[.3,.72,.16],density:3.84,hardness:6.5,tough:.45,habit:"dodeca",price:1800,rarity:4,matrix:"serpentine",note:"\u706B\u5F69\u80DC\u8FC7\u94BB\u77F3\u7684\u7EFF\u5B9D\u77F3",rough:[.33,.48,.22]},diamond:{name:"\u94BB\u77F3",contrast:!0,envI:1,ior:2.417,disp:.044,tint:[.985,.985,.975],density:3.52,hardness:10,tough:.7,habit:"octahedron",price:2600,rarity:4,matrix:"kimberlite",note:"\u5149\u7684\u56DA\u7B3C\uFF1A\u4E00\u8FDB\u53BB\u5C31\u51FA\u4E0D\u6765",rough:[.62,.62,.58]}},Gp=["amethyst","aquamarine","emerald","ruby","sapphire","demantoid","diamond"],Wp=2.6,nM=3.25;function Ru(n,e){return n*Math.pow(nM,3)*.001*e/.2}var di={silver:{name:"925 \u94F6",color:[.97,.96,.93],rough:.14,price:40},gold:{name:"18K \u9EC4\u91D1",color:[1,.77,.36],rough:.12,price:260},rose:{name:"18K \u73AB\u7470\u91D1",color:[.97,.66,.55],rough:.13,price:260},platinum:{name:"\u94C2\u91D1",color:[.86,.86,.85],rough:.1,price:420}};var qr=192,bs=16,iM=`
attribute float fid;
attribute vec3 bary;
attribute vec3 emask;
varying vec3 vPos;
varying vec3 vN;
varying float vFid;
varying vec3 vBary;
varying vec3 vMask;
void main() {
  vPos = position;
  vN = normal;
  vFid = fid;
  vBary = bary;
  vMask = emask;
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}
`,sM=`
precision highp float;
precision highp sampler2D;
#define MAXP ${qr}
#define MAXI ${bs}
#define MAXB 6
uniform sampler2D uPlanes;     // row0: n.xyz, d   row1: polish, highlight, -, -
uniform int uNumPlanes;
uniform vec3 uCamObj;
uniform mat3 uRot;             // \u7269\u4F53 \u2192 \u4E16\u754C\uFF08\u53D6\u73AF\u5883\u7528\uFF09
uniform samplerCube uEnv;
uniform vec3 uIor;
uniform vec3 uSigma;
uniform float uEnvI;
uniform float uLight;          // 0..1 \u6574\u4F53\u4EAE\u5EA6\uFF08\u5F00\u7BB1\u6E10\u4EAE\uFF09
uniform float uFrostLod;
uniform vec4 uIncl[MAXI];      // xyz \u4E2D\u5FC3 w \u534A\u5F84
uniform vec4 uInclCol[MAXI];   // rgb \u989C\u8272 a \u4E0D\u900F\u660E\u5EA6
uniform int uNumIncl;
uniform vec4 uFeather;         // \u7FBD\u88C2\u5E73\u9762 n.xyz, d
uniform vec4 uFeatherC;        // \u4E2D\u5FC3 xyz\uFF0C\u534A\u5F84 w\uFF080 = \u65E0\uFF09
uniform float uCloud;          // \u96FE\u72B6\uFF08\u964D\u4F4E\u900F\u660E\u5EA6\uFF09
uniform vec3 uEdgeCol;
uniform float uEdge;           // \u523B\u9762\u68F1\u7EBF\u663E\u793A\u5F3A\u5EA6\uFF08\u5207\u78E8\u65F6\uFF09
uniform float uSeed;
uniform vec3 uGlow;            // \u900F\u5149\u706F\uFF1A\u4F53\u5185\u81EA\u53D1\u5149
varying vec3 vPos;
varying vec3 vN;
varying float vFid;
varying vec3 vBary;
varying vec3 vMask;

vec4 planeAt(int i) { return texelFetch(uPlanes, ivec2(i, 0), 0); }
vec4 infoAt(int i) { return texelFetch(uPlanes, ivec2(i, 1), 0); }

vec3 hash3(vec3 p) {
  p = fract(p * vec3(443.897, 441.423, 437.195) + uSeed);
  p += dot(p, p.yzx + 19.19);
  return fract((p.xxy + p.yzz) * p.zyx);
}

vec3 env(vec3 dObj, float lod) {
  vec3 w = normalize(uRot * dObj);
  return textureLod(uEnv, w, lod).rgb * uEnvI;
}

vec3 vnoise3(vec3 p) {
  vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// \u78E8\u7802\u9762\uFF1A\u5E73\u6ED1\u566A\u58F0\u6270\u52A8\u6CD5\u7EBF\uFF08\u4E0D\u662F\u9010\u50CF\u7D20\u968F\u673A\uFF0C\u907F\u514D"\u96EA\u82B1"\uFF09\uFF0C\u6A21\u7CCA\u4EA4\u7ED9\u73AF\u5883\u56FE mip
vec3 frostN(vec3 n, vec3 p, float pol) {
  if (pol > 0.995) return n;
  vec3 j = (vnoise3(p * 7.0) - 0.5) + (vnoise3(p * 19.0) - 0.5) * 0.5;
  return normalize(n + j * (1.0 - pol) * 0.32);
}

// \u8FD4\u56DE\u8BE5\u6BB5\u5149\u7EBF\u7A7F\u8FC7\u5305\u4F53\u7684\u906E\u6321
vec3 inclusions(vec3 p0, vec3 d, float tmax, inout vec3 add) {
  vec3 att = vec3(1.0);
  for (int i = 0; i < MAXI; i++) {
    if (i >= uNumIncl) break;
    vec4 s = uIncl[i];
    vec3 oc = p0 - s.xyz;
    float b = dot(oc, d);
    float c = dot(oc, oc) - s.w * s.w;
    float h = b * b - c;
    if (h > 0.0) {
      float t = -b - sqrt(h);
      if (t > 0.0 && t < tmax) {
        float edge = clamp(h / (s.w * s.w), 0.0, 1.0);
        vec4 ic = uInclCol[i];
        if (ic.a < 0.0) add += ic.rgb * (-ic.a) * edge * edge * 1.5; // \u53D1\u5149\u5305\u4F53\uFF08\u661F\u6CB3\uFF09
        else att *= mix(vec3(1.0), ic.rgb, ic.a * (0.55 + 0.45 * edge));
      }
    }
  }
  // \u7FBD\u88C2\uFF1A\u4E00\u7247\u5E26\u7834\u788E\u8FB9\u7F18\u7684\u5E73\u9762\uFF0C\u767D\u8272\u53CD\u5149
  if (uFeatherC.w > 0.0) {
    float dn = dot(uFeather.xyz, d);
    if (abs(dn) > 1e-4) {
      float t = (uFeather.w - dot(uFeather.xyz, p0)) / dn;
      if (t > 0.0 && t < tmax) {
        vec3 q = p0 + d * t;
        float r = length(q - uFeatherC.xyz) / uFeatherC.w;
        float n = hash3(floor(q * 34.0)).x;
        float m = smoothstep(1.0, 0.75, r + n * 0.25);
        att *= 1.0 - 0.55 * m;
        add += m * 0.35 * env(reflect(d, uFeather.xyz), 3.0);
      }
    }
  }
  return att;
}

void main() {
  int fi = int(vFid + 0.5);
  vec4 info = infoAt(fi);
  float pol = info.x;
  vec3 N = normalize(vN);
  vec3 P = vPos;
  vec3 Vd = normalize(P - uCamObj);
  vec3 Nf = frostN(N, P, pol);
  float lodS = (1.0 - pol) * uFrostLod;

  float iorG = uIor.g;
  float F0 = pow((iorG - 1.0) / (iorG + 1.0), 2.0);
  float cosi = clamp(-dot(Vd, Nf), 0.0, 1.0);
  float Fr = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
  vec3 col = env(reflect(Vd, Nf), lodS) * Fr;

  vec3 d = refract(Vd, Nf, 1.0 / iorG);
  vec3 thr = vec3(1.0 - Fr);
  vec3 p = P;
  vec3 extra = vec3(0.0);
  float travelled = 0.0;
  float frostAcc = 1.0 - pol;

  for (int b = 0; b < MAXB; b++) {
    float tmin = 1e9;
    int ei = -1;
    for (int i = 0; i < MAXP; i++) {
      if (i >= uNumPlanes) break;
      vec4 pl = planeAt(i);
      float dn = dot(pl.xyz, d);
      if (dn > 1e-5) {
        float t = (pl.w - dot(pl.xyz, p)) / dn;
        if (t < tmin) { tmin = t; ei = i; }
      }
    }
    if (ei < 0) break;
    tmin = max(tmin, 0.0);
    thr *= inclusions(p, d, tmin, extra);
    thr *= exp(-uSigma * tmin);
    travelled += tmin;
    p += d * tmin;
    vec4 pl = planeAt(ei);
    float pe = infoAt(ei).x;
    frostAcc = max(frostAcc, 1.0 - pe);
    vec3 n = frostN(pl.xyz, p, pe);
    float lodE = mix((1.0 - pe) * uFrostLod, 4.5, uCloud * 0.6);
    float c = clamp(dot(d, n), 0.0, 1.0);
    float k = 1.0 - iorG * iorG * (1.0 - c * c);
    if (k > 0.0) {
      float ct = sqrt(k);
      float Fe = F0 + (1.0 - F0) * pow(1.0 - ct, 5.0);
      vec3 oR = refract(d, -n, uIor.r);
      vec3 oG = refract(d, -n, uIor.g);
      vec3 oB = refract(d, -n, uIor.b);
      vec3 o = vec3(0.0);
      if (dot(oR, oR) > 0.0) o.r = env(oR, lodE).r;
      if (dot(oG, oG) > 0.0) o.g = env(oG, lodE).g;
      if (dot(oB, oB) > 0.0) o.b = env(oB, lodE).b;
      col += thr * (1.0 - Fe) * o;
      thr *= Fe;
    }
    d = reflect(d, n);
    if (max(thr.r, max(thr.g, thr.b)) < 0.015) break;
  }
  // \u5269\u4E0B\u7684\u80FD\u91CF\u6309\u6700\u540E\u65B9\u5411\u6F2B\u51FA\u53BB\uFF08\u907F\u514D\u6B7B\u9ED1\uFF09
  col += thr * env(d, 5.0) * 0.6;
  col += extra;

  // \u96FE\u72B6\uFF1A\u4F53\u8272\u6F2B\u5C04
  vec3 body = exp(-uSigma * 0.8);
  col = mix(col, env(N, 6.0) * body * 1.6 + col * 0.25, uCloud);
  // \u78E8\u7802\uFF1A\u6574\u4F53\u8499\u4E00\u5C42\u67D4\u5149
  col = mix(col, (env(N, 6.5) * 0.9 + env(reflect(Vd, N), 5.0) * 0.6) * mix(vec3(1.0), body, 0.65), frostAcc * 0.55 * (1.0 - pol));
  col += uGlow * body;
  col *= uLight;

  // \u523B\u9762\u68F1\u7EBF\uFF08\u5207\u78E8\u65F6\u63D0\u793A\uFF09
  if (uEdge > 0.001) {
    vec3 bb = vBary + (1.0 - vMask);
    float e = min(bb.x, min(bb.y, bb.z));
    float w = fwidth(e) * 1.2;
    float line = 1.0 - smoothstep(0.0, w, e);
    col = mix(col, uEdgeCol, line * uEdge);
  }
  // \u5F53\u524D\u5207\u78E8\u5C42\u9AD8\u4EAE
  col += info.y * vec3(0.10, 0.07, 0.03);

  gl_FragColor = vec4(col, 1.0);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}
`;function Xp(n){let e=new Float32Array(qr*2*4),t=new Gi(e,qr,2,Nn,Hn);t.minFilter=t.magFilter=jt,t.needsUpdate=!0;let i=[],s=[];for(let o=0;o<bs;o++)i.push(new ct),s.push(new ct(1,1,1,0));let r=new It({vertexShader:iM,fragmentShader:sM,uniforms:{uPlanes:{value:t},uNumPlanes:{value:0},uCamObj:{value:new M},uRot:{value:new Ye},uEnv:{value:n},uIor:{value:new M(1.5,1.5,1.5)},uSigma:{value:new M},uEnvI:{value:1},uLight:{value:1},uFrostLod:{value:5.5},uIncl:{value:i},uInclCol:{value:s},uNumIncl:{value:0},uFeather:{value:new ct(0,1,0,0)},uFeatherC:{value:new ct(0,0,0,0)},uCloud:{value:0},uEdgeCol:{value:new Ne(16769712)},uEdge:{value:0},uSeed:{value:.37},uGlow:{value:new M}},extensions:{derivatives:!0}});return r.userData.data=e,r.userData.tex=t,r}var qp=new Ce,Cu=new M;function Bn(n){let e=n>>>0||1;return()=>(e^=e<<13,e>>>=0,e^=e>>>17,e^=e<<5,e>>>=0,e/4294967296)}var Rn=class{constructor(e,t={}){this.env=e,this.mat=Xp(e.cube),this.mesh=new me(new ut,this.mat),this.group=new Ze,this.group.add(this.mesh),this.planes=[],this.polish=[],this.highlight=[],this.setLook(t),t.planes&&this.setPlanes(t.planes)}setLook({species:e="amethyst",sat:t=1,clarity:i=.2,seed:s=1,cloud:r=0,tint:o=null}={}){this.species=e;let a=Tt[e],l=this.mat.uniforms,c=a.disp*Wp;l.uIor.value.set(a.ior-c*.5,a.ior,a.ior+c*.5);let h=o||a.tint,d=Math.max(.05,t)*.9;l.uSigma.value.set(-Math.log(h[0])*d,-Math.log(h[1])*d,-Math.log(h[2])*d),l.uCloud.value=r,l.uEnvI.value=a.envI||1,l.uEnv.value=a.contrast||!this.env.cubeColor?this.env.cube:this.env.cubeColor,l.uSeed.value=s%1e3/1e3,this.setClarity(i,s)}setClarity(e,t=1,i=1){let s=Bn(t*7919+13),r=this.mat.uniforms,o=Math.min(bs,Math.round(e*9+(e>.05?1:0)));for(let a=0;a<bs;a++)if(a<o){let l=(.018+s()*.05*(.4+e))*i;r.uIncl.value[a].set((s()-.5)*.9*i,(s()-.6)*.5*i,(s()-.5)*.9*i,l);let c=s()<.7;r.uInclCol.value[a].set(c?.05:.9,c?.04:.88,c?.03:.82,c?.85:.4)}else r.uIncl.value[a].set(0,0,0,0);if(r.uNumIncl.value=o,e>.45){let a=new M(s()-.5,s()-.5,s()-.5).normalize(),l=new M((s()-.5)*.6,(s()-.5)*.3,(s()-.5)*.6).multiplyScalar(i);r.uFeather.value.set(a.x,a.y,a.z,a.dot(l)),r.uFeatherC.value.set(l.x,l.y,l.z,(.25+e*.35)*i)}else r.uFeatherC.value.set(0,0,0,0)}setGalaxy(e,t=1){let i=Bn(e*31+5),s=this.mat.uniforms,r=new M(i()-.5,(i()-.5)*.4,i()-.5).normalize();for(let o=0;o<bs;o++){let a=(o/(bs-1)-.5)*1.1,l=r.clone().multiplyScalar(a*t).add(new M((i()-.5)*.25,(i()-.5)*.2,(i()-.5)*.25).multiplyScalar(t));s.uIncl.value[o].set(l.x,l.y,l.z,(.01+i()*.018)*t),s.uInclCol.value[o].set(1,.8+i()*.15,.45+i()*.2,-(.8+i()*.8))}s.uNumIncl.value=bs}addCrack(e,t,i){let s=this.mat.uniforms;s.uFeather.value.set(e.x,e.y,e.z,e.dot(t)),s.uFeatherC.value.set(t.x,t.y,t.z,i)}setPlanes(e,t=!1){let i=this.planes;this.planes=e.slice(0,qr),(!t||this.polish.length!==this.planes.length)&&(this.polish=this.planes.map((r,o)=>t&&i[o]&&this.polish[o]!=null?this.polish[o]:r.polish!=null?r.polish:1),this.highlight=this.planes.map(()=>0)),this.poly=Nt(this.planes);let s=Bp(this.poly);return this.mesh.geometry.dispose(),this.mesh.geometry=s,this.uploadPlanes(),this.poly}uploadPlanes(){let e=this.mat.userData.data,t=qr;for(let i=0;i<this.planes.length;i++){let s=this.planes[i];e[i*4]=s.n.x,e[i*4+1]=s.n.y,e[i*4+2]=s.n.z,e[i*4+3]=s.d,e[(t+i)*4]=this.polish[i],e[(t+i)*4+1]=this.highlight[i]||0}this.mat.uniforms.uNumPlanes.value=this.planes.length,this.mat.userData.tex.needsUpdate=!0}setPolishAll(e){this.polish=this.planes.map(()=>e),this.uploadPlanes()}setTierPolish(e,t){this.planes.forEach((i,s)=>{i.tier===e&&(this.polish[s]=t)}),this.uploadPlanes()}setHighlight(e){this.highlight=this.planes.map((t,i)=>e(t,i)),this.uploadPlanes()}volume(){return this.poly?ei(this.poly):0}update(e){this.mesh.updateWorldMatrix(!0,!1),qp.copy(this.mesh.matrixWorld).invert(),Cu.copy(e.position),e.parent&&e.getWorldPosition(Cu),this.mat.uniforms.uCamObj.value.copy(Cu.applyMatrix4(qp));let t=this.mesh.matrixWorld.elements,i=Math.hypot(t[0],t[1],t[2])||1,s=Math.hypot(t[4],t[5],t[6])||1,r=Math.hypot(t[8],t[9],t[10])||1;this.mat.uniforms.uRot.value.set(t[0]/i,t[4]/s,t[8]/r,t[1]/i,t[5]/s,t[9]/r,t[2]/i,t[6]/s,t[10]/r)}dispose(){this.mesh.geometry.dispose(),this.mat.dispose(),this.mat.userData.tex.dispose()}};var Tc={galaxy:{name:"\u661F\u6CB3",note:"\u4F53\u5185\u60AC\u7740\u4E00\u6CB3\u91D1\u661F\uFF0C\u8F6C\u52A8\u65F6\u660E\u706D"}};function rM(n,e){return n==="diamond"?Math.max(0,1-e*1.1):Math.max(0,Math.min(1,1-Math.abs(e-1.05)*1.5))}function oM(n,e){return n==="diamond"?["D","E","F","G","H","I","J","K","L","M"][Math.min(9,Math.floor(e*10))]+" \u8272":e<.55?"\u6D45\u6DE1":e<.8?"\u4E2D\u7B49":e<.95?"\u9C9C\u660E":e<1.2?"\u6D53\u8273":"\u6DF1\u6C89"}function aM(n){return n<.04?"FL \u65E0\u7455":n<.15?"VVS \u6781\u5FAE\u7455":n<.32?"VS \u5FAE\u7455":n<.55?"SI \u5C0F\u7455":"I \u91CD\u7455"}function lM(n){return n>=.9?"\u6781\u4F73":n>=.75?"\u5F88\u597D":n>=.55?"\u597D":n>=.35?"\u4E00\u822C":"\u5DEE"}function cM(n){return n>=.95?"\u6781\u4F73":n>=.82?"\u5F88\u597D":n>=.6?"\u597D":"\u5DEE"}function hM(n){let e=n>=0?n/.03:-n/.02;return Math.exp(-e*e)}function Ac(n){let e=Tt[n.species],t=rM(n.species,n.sat),i=Math.min(1,n.clarity+(n.crackInside?.38:0)),s=1-i,r=Object.values(n.tierErr||{}),o=r.length?r.reduce((g,m)=>g+hM(m),0)/r.length:.3,a=Math.pow(Math.max(0,Math.min(1,n.polish??0)),1.6),l=Bn((n.seed||1)*31+7),c=.24*t+.24*s+.36*o+.16*a+(l()-.35)*.05;n.crackInside&&n.crackSevere&&(c=Math.min(c,.3));let h=c>=.86?4:c>=.72?3:c>=.55?2:c>=.38?1:0,d=!!(n.rare&&h>=3),u=n.carat||0,f=n.metal?di[n.metal].price:0,p=[.06,.25,.7,1.25,2.3][h],v=Math.round((e.price*Math.pow(Math.max(.05,u),1.5)*p*(d?3.2:1)+f+(n.kind&&n.kind!=="loose"?120:0))/10)*10;return{q:c,grade:h,gradeInfo:Fn[h],unique:d,value:v,scores:{color:t,clarity:s,cut:o,polish:a},words:{color:oM(n.species,n.sat),clarity:aM(i),cut:lM(o),polish:cM(n.polish??0),carat:u.toFixed(2)+" ct"},text:uM(n,{color:t,clarity:s,cut:o,polish:a,g:h,unique:d,clarityEff:i})}}function uM(n,e){let t=Tt[n.species];if(e.unique)return`${Tc[n.rare].note}\u3002\u8FD9\u5757${t.name}\uFF0C\u4E16\u4E0A\u53EA\u6B64\u4E00\u9897\u3002`;let i=[],s=Object.entries({cut:e.cut,clarity:e.clarity,color:e.color,polish:e.polish}).sort((l,c)=>l[1]-c[1])[0];e.g>=4?i.push(n.species==="diamond"?"\u5149\u4E00\u8FDB\u53BB\u5C31\u51FA\u4E0D\u6765\uFF0C\u516B\u5FC3\u516B\u7BAD\uFF0C\u6EE1\u9762\u662F\u706B\u3002":"\u8272\u6B63\u706B\u8DB3\uFF0C\u6BCF\u4E00\u9762\u90FD\u5728\u8BF4\u8BDD\u3002"):e.g===3&&i.push("\u523B\u9762\u4EA4\u5F97\u5229\u843D\uFF0C\u8F6C\u4E00\u4E0B\uFF0C\u5149\u5C31\u8DDF\u7740\u8DD1\u3002");let r=Object.values(n.tierErr||{}),o=r.filter(l=>l>.04).length,a=r.filter(l=>l<-.03).length;return s[0]==="cut"&&s[1]<.7?o>=a?i.push("\u523B\u9762\u6CA1\u4EA4\u4E0A\u70B9\uFF0C\u5149\u4ECE\u5E95\u4E0B\u6F0F\u8D70\u4E86\uFF0C\u53F0\u9762\u91CC\u4E00\u7247\u6697\u7A97\u3002"):i.push("\u78E8\u8FC7\u4E86\u5934\uFF0C\u6BD4\u4F8B\u8D70\u4E86\u6837\uFF0C\u514B\u62C9\u4E5F\u4E22\u4E86\u3002"):s[0]==="clarity"&&s[1]<.7?i.push(n.crackInside?"\u5F00\u77F3\u65F6\u90A3\u4E00\u9524\uFF0C\u5728\u8179\u4E2D\u7559\u4E0B\u4E86\u4E00\u9053\u767D\u7D6E\u3002":"\u8179\u4E2D\u6709\u5305\u4F53\uFF0C\u8FCE\u5149\u53EF\u89C1\u3002"):s[0]==="color"&&s[1]<.7?i.push(n.species==="diamond"?"\u5E26\u4E86\u4E9B\u9EC4\u6C14\uFF0C\u4E0D\u591F\u767D\u3002":n.sat<1?"\u989C\u8272\u504F\u6DE1\uFF0C\u50CF\u662F\u6D17\u8FC7\u4E00\u904D\u3002":"\u8272\u592A\u6D53\uFF0C\u6697\u5904\u53D1\u9ED1\u3002"):s[0]==="polish"&&s[1]<.7&&i.push("\u9762\u4E0A\u8FD8\u7559\u7740\u7802\u75D5\uFF0C\u5149\u662F\u7CCA\u7684\u3002"),i.length||i.push("\u4E2D\u89C4\u4E2D\u77E9\uFF0C\u662F\u4E00\u9897\u80FD\u5356\u7684\u597D\u77F3\u5934\u3002"),i.join("")}function Rc(n){let e=Tt[n.species],t=n.kind==="ring"?"\u6212":n.kind==="pendant"?"\u5760":"\u88F8\u77F3",i=n.metal?{silver:"\u94F6",gold:"\u91D1",rose:"\u73AB\u7470\u91D1",platinum:"\u94C2"}[n.metal]:"";return n.kind==="loose"||!n.kind?e.name+"\u88F8\u77F3":`${e.name}${i}${t}`}function dM(n,e,t={}){let i=di[e];return new qi({color:new Ne().setRGB(...i.color,Vt),metalness:1,roughness:i.rough,envMap:n.metal,envMapIntensity:.95,...t})}function sa(n,e,t=0){let i=new M(Math.cos(e),0,Math.sin(e)),s=1/0;for(let r of n){let o=r.n.dot(i);o>1e-4&&(s=Math.min(s,(r.d-r.n.y*t)/o))}return s}function fM(n){let e=document.createElement("canvas");e.width=1024,e.height=64;let t=e.getContext("2d");t.clearRect(0,0,1024,64),t.font='600 38px "BS Serif", "Noto Serif SC", serif',t.textAlign="center",t.textBaseline="middle",t.fillStyle="rgba(30,22,14,0.9)",t.fillText(n,256,34);let i=new Yn(e);return i.colorSpace=Vt,i.wrapS=Ei,i}function pM(n,e,t,i=160){let s=[],r=Math.min(e,t)*.42,o=[[n+e-r,t/2-r,0],[n+r,t/2-r,Math.PI/2],[n+r,-t/2+r,Math.PI],[n+e-r,-t/2+r,Math.PI*1.5]];for(let[u,f,p]of o)for(let v=0;v<=6;v++){let g=p+v/6*Math.PI/2;s.push([u+Math.cos(g)*r,f+Math.sin(g)*r])}let a=s.length,l=[],c=[],h=[];for(let u=0;u<=i;u++){let f=u/i*Math.PI*2,p=Math.cos(f),v=Math.sin(f),g=Math.max(0,v),m=1+.35*Math.pow(g,6);for(let _=0;_<a;_++){let[T,y]=s[_],A=n+(T-n)*m;l.push(A*p,A*v,y*(1+.25*Math.pow(g,6)))}}for(let u=0;u<i;u++)for(let f=0;f<a;f++){let p=u*a+f,v=u*a+(f+1)%a,g=(u+1)*a+f,m=(u+1)*a+(f+1)%a;h.push(p,g,v,v,g,m)}let d=new ut;return d.setAttribute("position",new ze(l,3)),d.setIndex(h),d.computeVertexNormals(),d}var Cc=class{constructor(e,t,i,s,r,o,a,l){this.mat=e,this.base=t,this.girdle=i,this.phi=s,this.gemTopY=r,this.crownInset=o,this.r=a,this.up=l,this.t=0,this.mesh=new me(new ut,e),this.mesh.castShadow=!0,this.cap=new me(new Ys(a*1.05,16,12),e),this.build()}points(e){let t=new M(Math.cos(this.phi),0,Math.sin(this.phi)),i=this.girdle,s=this.base,r=s.clone().lerp(i,.55).addScaledVector(t,this.r*.6),o=i.clone().addScaledVector(this.up,this.gemTopY-i.y+this.r*2.5).addScaledVector(t,this.r*.4),a=i.clone().addScaledVector(t,-this.crownInset).setY(this.gemTopY-(this.gemTopY-i.y)*.55),l=o.clone().lerp(a,e),c=i.clone().addScaledVector(this.up,this.r*1.2*(1-e)+this.r*.9*e).addScaledVector(t,this.r*.25*e);return[s,r,i,c,l]}build(){let e=this.points(this.t),t=new Xi(e,!1,"centripetal"),i=new fs(t,28,this.r,10,!1);this.mesh.geometry.dispose(),this.mesh.geometry=i,this.cap.position.copy(e[e.length-1])}setT(e){this.t=e,this.build()}};function Pc(n,e){let t=new Ze,i=dM(n,e.metal),s=e.planes,r=e.gemScaleMM,o=-1/0,a=1/0;for(let y of s)y.n.y>.999&&(o=y.d);a=-1/0;for(let y of s)y.n.y<-.2&&(a=Math.max(a,0));let l=1/0,c=new M(0,-1,0);for(let y of s){let A=y.n.dot(c);A>1e-4&&(l=Math.min(l,y.d/A))}let h=o*r,d=l*r,u=new Ze,f=new Ze;t.add(f),f.add(u);let p=[],v=e.prongs||4,g=s.some(y=>y.tier==="pav1"),m=Math.PI/4,_=Math.max(.38,r*.13),T=new M(0,1,0);if(e.kind==="ring"){let x=new me(pM(8.6,1.7,2.3),i);if(x.castShadow=!0,t.add(x),e.engrave){let k=fM(e.engrave),W=new me(new bt(8.6+.02,8.6+.02,2.3*.55,96,1,!0),new En({map:k,transparent:!0,side:Wt,depthWrite:!1}));W.rotation.x=Math.PI/2,W.rotation.y=Math.PI*.75,t.add(W)}let b=8.6+1.7+d*.82+.4;f.position.set(0,b,0);let L=sa(s,0)*r,P=new me(new Ut(L*.92,_*.55,10,64),i);P.rotation.x=Math.PI/2,P.position.y=-d*.22,f.add(P);let U=new me(new Ut(L*.48,_*.5,10,48),i);U.rotation.x=Math.PI/2,U.position.y=-d*.68,f.add(U);for(let k=0;k<v;k++){let W=m+k/v*Math.PI*2,I=sa(s,W)*r,X=new M(Math.cos(W),0,Math.sin(W)),J=X.clone().multiplyScalar(Math.min(2.3*.45,I*.3)).setY(-b+8.6+1.7*.6);J.x=X.x*I*.25,J.z=Math.max(-2.3*.4,Math.min(2.3*.4,X.z*I*.5));let q=X.clone().multiplyScalar(I+_*.55).setY(0),re=new Cc(i,J,q,W,h,_*.9,_,T);f.add(re.mesh),f.add(re.cap),p.push(re)}}else{f.rotation.x=Math.PI/2;let y=sa(s,0)*r,A=new me(new Ut(y*.9,_*.55,10,64),i);A.rotation.x=Math.PI/2,A.position.y=-d*.3,f.add(A);let w=new me(new Ut(y*.45,_*.5,10,48),i);w.rotation.x=Math.PI/2,w.position.y=-d*.72,f.add(w);for(let q=0;q<v;q++){let re=m+q/v*Math.PI*2,Z=sa(s,re)*r,ne=new M(Math.cos(re),0,Math.sin(re)),oe=ne.clone().multiplyScalar(Z*.45).setY(-d*.72),Le=ne.clone().multiplyScalar(Z+_*.55).setY(0),Ge=new Cc(i,oe,Le,re,h,_*.9,_,T);f.add(Ge.mesh),f.add(Ge.cap),p.push(Ge)}let x=sa(s,-Math.PI/2)*r,b=new me(new Ut(1.5,.42,12,40),i);b.position.set(0,x+2.2,-.2),b.rotation.y=Math.PI/2,t.add(b);let L=new me(new Ut(.75,.25,10,28),i);L.position.set(0,x+.9,-.2),t.add(L);let P=64,U=new Ut(.55,.16,8,18);U.scale(1.35,1,1);let k=new Ws(U,i,P*2),W=new Ce,I=new Pt,X=new M(1,1,1),J=0;for(let q of[-1,1]){let re=new M(0,x+2.2+1.2,-.2);for(let Z=0;Z<P;Z++){let ne=(Z+1)/P,oe=new M(q*(Math.sin(ne*Math.PI*.5)*16),x+3.4+ne*46-Math.sin(ne*Math.PI)*4,-.2-ne*6),Le=oe.clone().sub(re).normalize();I.setFromUnitVectors(new M(1,0,0),Le),Z%2&&I.multiply(new Pt().setFromAxisAngle(new M(1,0,0),Math.PI/2)),W.compose(re.clone().lerp(oe,.5),I,X),k.setMatrixAt(J++,W),re=oe}}t.add(k)}return{group:t,head:f,gemGroup:u,prongs:p,mat:i,crownH:h,pavD:d,setProngs(y){p.forEach(A=>A.setT(y))},dispose(){t.traverse(y=>{y.geometry&&y.geometry.dispose()}),i.dispose()}}}function Ss(n,e,t,i){let s=(Math.imul(n,73856093)^Math.imul(e,19349663)^Math.imul(t,83492791)^Math.imul(i,-1640531535))>>>0;return s=(s^s>>>13)>>>0,s=Math.imul(s,1274126177)>>>0,s=(s^s>>>16)>>>0,s/4294967295}var Pu=n=>n*n*(3-2*n);function mM(n,e,t,i){let s=Math.floor(n),r=Math.floor(e),o=Math.floor(t),a=s+4096,l=r+4096,c=o+4096,h=Pu(n-s),d=Pu(e-r),u=Pu(t-o),f=(v,g,m)=>v+(g-v)*m;return f(f(f(Ss(a,l,c,i),Ss(a+1,l,c,i),h),f(Ss(a,l+1,c,i),Ss(a+1,l+1,c,i),h),d),f(f(Ss(a,l,c+1,i),Ss(a+1,l,c+1,i),h),f(Ss(a,l+1,c+1,i),Ss(a+1,l+1,c+1,i),h),d),u)*2-1}function Yr(n,e,t,i,s){let r=.5,o=0;for(let a=0;a<i;a++)o+=r*mM(n,e,t,s+a*17>>>0),n*=2.03,e*=2.03,t*=2.03,r*=.5;return o}var Yp=(n,e,t)=>{let i=Math.max(0,Math.min(1,(t-n)/(e-n)));return i*i*(3-2*i)};function Jp(n,e,t,i){let s=i.seed>>>0,r=Yr(n*.6+11,e*.6+11,t*.6+11,2,s+1),o=Yr(n*.6+23,e*.6+23,t*.6+23,2,s+2),a=Yr(n*.6+37,e*.6+37,t*.6+37,2,s+3),l=n*i.scale+r*i.warp,c=e*i.scale+o*i.warp,h=t*i.scale+a*i.warp,d=Yr(l,c,h,4,s+5)*.5+.5,u=Yp(i.thr,i.thr+.16,d),f=Math.max(0,1-Math.abs(Yr(l*1.9+7,c*1.9+7,h*1.9+7,3,s+9)));u=Math.max(u,Math.pow(f,10)*i.vein);let p=Yr(n*9+r*.5,e*9+o*.5,t*9+a*.5,3,s+13)*.5+.5,v=Yp(.4,.64,p)*i.cotton;return[u,v]}var Iu=`
uniform vec4 uJ;    // scale, thr, vein, warp
uniform vec4 uJ2;   // cotton, zhong, seed(float), _
float jh(ivec3 p, uint s) {
  uint h = (uint(p.x) * 73856093u) ^ (uint(p.y) * 19349663u) ^ (uint(p.z) * 83492791u) ^ (s * 2654435761u);
  h ^= h >> 13u; h *= 1274126177u; h ^= h >> 16u;
  return float(h) * (1.0 / 4294967295.0);
}
float jn(vec3 x, uint s) {
  vec3 fl = floor(x);
  ivec3 i = ivec3(fl) + 4096;
  vec3 f = x - fl; f = f * f * (3.0 - 2.0 * f);
  float a = mix(mix(jh(i, s), jh(i + ivec3(1,0,0), s), f.x), mix(jh(i + ivec3(0,1,0), s), jh(i + ivec3(1,1,0), s), f.x), f.y);
  float b = mix(mix(jh(i + ivec3(0,0,1), s), jh(i + ivec3(1,0,1), s), f.x), mix(jh(i + ivec3(0,1,1), s), jh(i + ivec3(1,1,1), s), f.x), f.y);
  return mix(a, b, f.z) * 2.0 - 1.0;
}
float jfbm(vec3 x, int oct, uint s) {
  float a = 0.5, v = 0.0;
  for (int o = 0; o < 4; o++) { if (o >= oct) break; v += a * jn(x, s + uint(o) * 17u); x *= 2.03; a *= 0.5; }
  return v;
}
// \u8FD4\u56DE (green, cotton)
vec2 jadeAt(vec3 p) {
  uint s = uint(uJ2.z + 0.5);
  vec3 w = vec3(jfbm(p * 0.6 + 11.0, 2, s + 1u), jfbm(p * 0.6 + 23.0, 2, s + 2u), jfbm(p * 0.6 + 37.0, 2, s + 3u));
  vec3 q = p * uJ.x + w * uJ.w;
  float g = jfbm(q, 4, s + 5u) * 0.5 + 0.5;
  float green = smoothstep(uJ.y, uJ.y + 0.16, g);
  float vv = max(0.0, 1.0 - abs(jfbm(q * 1.9 + 7.0, 3, s + 9u)));
  green = max(green, pow(vv, 10.0) * uJ.z);
  float c = jfbm(p * 9.0 + w * 0.5, 3, s + 13u) * 0.5 + 0.5;
  float cotton = smoothstep(0.4, 0.64, c) * uJ2.x;
  return vec2(green, cotton);
}
`;var Ic={green:{name:"\u7EFF",col:[.06,.55,.2],deep:[.015,.36,.09]},lavender:{name:"\u7D2B\u7F57\u5170",col:[.6,.48,.8],deep:[.45,.3,.7]},yellow:{name:"\u9EC4\u7FE1",col:[.86,.58,.16],deep:[.7,.36,.06]},black:{name:"\u58A8\u7FE0",col:[.07,.1,.07],deep:[.03,.05,.03]},none:{name:"\u65E0\u8272",col:[.86,.9,.86],deep:[.8,.84,.8]}},ns={huangsha:{name:"\u9EC4\u6C99\u76AE",col:[.5,.42,.3]},wusha:{name:"\u9ED1\u4E4C\u6C99",col:[.11,.11,.1]},baiyan:{name:"\u767D\u76D0\u6C99",col:[.72,.69,.62]},hongpi:{name:"\u7EA2\u8721\u76AE",col:[.5,.25,.14]}};function Lc(n){return n>.82?"\u73BB\u7483\u79CD":n>.62?"\u51B0\u79CD":n>.44?"\u7CEF\u51B0\u79CD":n>.26?"\u7CEF\u79CD":"\u8C46\u79CD"}function $p(n){return .04+Math.pow(1-n,2.2)*.72}function Lu(n){let e=Math.pow(n,.8);return[.6+.3*e,.68+.25*e,.58+.29*e]}function ti(n,e={}){let t=Bn((Math.imul(n+17,2654435761)^1540483477)>>>0);for(let u=0;u<5;u++)t();let i=e.zhong??Math.min(.97,Math.pow(t(),1.5)),s=t(),r=e.hue||(s<.58?"green":s<.72?"lavender":s<.82?"yellow":s<.87?"black":"none"),o=e.colorAmt??Math.pow(t(),1.6),a={seed:n*7+3>>>0,scale:1.3+t()*1.4,thr:.78-o*.42,vein:.3+t()*.6,warp:.6+t()*.9,cotton:e.cotton??Math.min(1,(1-i)*.9*t()+.1)},l=t(),c=i>.55?l<.5?"wusha":l<.75?"hongpi":"huangsha":l<.45?"huangsha":l<.8?"baiyan":"wusha",h=t()<.22?{n:[t()-.5,t()-.5,t()-.5],d:(t()-.5)*.6,r:.5+t()*.5}:null;if(h){let u=Math.hypot(...h.n)||1;h.n=h.n.map(f=>f/u)}let d={kind:"jade",id:"j"+n.toString(36),seed:n,zhong:i,hue:r,colorAmt:o,J:a,rind:c,crack:h,lump:1+t()*.25,songhua:o>.45&&r!=="none"?!0:t()<.15,mang:i>.55?t()<.75:t()<.2};return d.ask=Math.round((620+(d.songhua?1250:0)+(d.mang?1e3:0)+(c==="wusha"||c==="hongpi"?680:0))*(.8+t()*.5)*d.lump/10)*10,d}function Es(n,e){let t=0,i=0,s=0,r=0,o=[];for(let l of e){let[c,h]=Jp(l[0],l[1],l[2],n.J);t+=c,i=Math.max(i,c),s+=h,r++,o.push(c)}t/=Math.max(1,r),s/=Math.max(1,r);let a=0;for(let l of o)a+=(l-t)*(l-t);return{green:t,gmax:i,cotton:s,even:1-Math.sqrt(a/Math.max(1,r))*2}}function Nc(n,e){return n==="none"||e<.08?"\u767D\u5E95":n==="green"?e>.68?"\u5E1D\u738B\u7EFF":e>.42?"\u9633\u7EFF":e>.2?"\u98D8\u7EFF":"\u98D8\u82B1":n==="lavender"?e>.5?"\u6D53\u7D2B\u7F57\u5170":e>.2?"\u7D2B\u7F57\u5170":"\u6625\u5E26\u5F69":n==="yellow"?e>.45?"\u9EC4\u7FE1":"\u98D8\u9EC4":e>.4?"\u58A8\u7FE0":"\u98D8\u58A8"}var Cn={bangle:{name:"\u624B\u956F",mm:33.7,note:"\u6700\u5403\u6599 \xB7 \u6700\u503C\u94B1",mult:3},buckle:{name:"\u5E73\u5B89\u6263",mm:20,note:"\u5BD3\u610F\u597D \xB7 \u597D\u51FA\u624B",mult:1.6},cabochon:{name:"\u86CB\u9762",mm:9,note:"\u53EA\u53D6\u6700\u597D\u7684\u4E00\u5C0F\u5757",mult:1.25}};function Jr(n){let e=n.zhong,t={green:1,lavender:.75,yellow:.55,black:.6,none:.25}[n.hue],i=n.hue==="none"?.3+.1*e:Math.min(1,n.green*1.25)*t+.25*(1-t)*n.green,s=Math.max(0,1-n.cotton*1.4-(n.cracked?.6:0)),r=Math.pow(Math.max(0,Math.min(1,n.polish)),1.4)*(n.shape??1),o=.36*e+.32*i+.18*s+.14*r;n.cracked&&(o=Math.min(o,.5));let a=o>=.8?4:o>=.64?3:o>=.48?2:o>=.32?1:0,l=n.hue==="green"&&e>.82&&n.green>.62&&!n.cracked,c=24+Math.pow(e,3)*1600,h=1+i*9*t,d=Math.round(c*h*Cn[n.product].mult*(.35+s*.65)*(.6+r*.4)*(l?2.5:1)*(n.metal?1.1:1)/10)*10+(n.metal?260:0),u={zhong:Lc(e),color:Nc(n.hue,n.green),clean:n.cracked?"\u6709\u88C2":n.cotton<.06?"\u65E0\u68C9":n.cotton<.18?"\u5C11\u68C9":"\u591A\u68C9",work:r>.9?"\u6781\u4F73":r>.75?"\u5F88\u597D":r>.55?"\u597D":"\u4E00\u822C"};return{q:o,grade:a,gradeInfo:Fn[a],unique:l,value:d,words:u,text:gM(n,u,l,a)}}function gM(n,e,t,i){if(t)return"\u73BB\u7483\u5730\u5B50\u4E0A\u4E00\u6C6A\u5E1D\u738B\u7EFF\uFF0C\u706F\u4E0B\u8D77\u8367\u3002\u8FD9\u6837\u7684\u6599\uFF0C\u4E16\u4E0A\u53EA\u6B64\u4E00\u4EF6\u3002";let s=[];return n.zhong>.62?s.push(`${e.zhong}\uFF0C\u6C34\u5934\u8DB3\uFF0C\u706F\u4E00\u6253\u5C31\u900F\u3002`):n.zhong>.3?s.push(`${e.zhong}\uFF0C\u7EC6\u7CEF\u6E29\u6DA6\u3002`):s.push("\u8C46\u79CD\uFF0C\u9897\u7C92\u7C97\uFF0C\u6C34\u5934\u77ED\u3002"),e.color==="\u5E1D\u738B\u7EFF"||e.color==="\u9633\u7EFF"?s.push(`${e.color}\u6B63\u800C\u5300\uFF0C\u6EE1\u773C\u7684\u6625\u8272\u3002`):e.color.includes("\u98D8")?s.push("\u8272\u98D8\u5728\u5E95\u5B50\u4E0A\uFF0C\u53D6\u6599\u53D6\u5F97\u5DE7\u3002"):e.color==="\u767D\u5E95"?s.push("\u65E0\u8272\uFF0C\u9760\u79CD\u53D6\u80DC\u3002"):s.push(`${e.color}\uFF0C\u5C11\u89C1\u7684\u989C\u8272\u3002`),n.cracked?s.push("\u53EF\u60DC\u6709\u4E00\u9053\u88C2\uFF0C\u8D70\u4E86\u4EF7\u3002"):n.cotton>.18&&s.push("\u68C9\u591A\u4E86\u4E9B\uFF0C\u5E95\u5B50\u53D1\u767D\u3002"),i>=3&&!n.cracked&&s.push("\u503C\u5F97\u7559\u7740\u3002"),s.join("")}function Dc(n){let e=Cn[n.product].name,t=Nc(n.hue,n.green);return`${Lc(n.zhong)}${t==="\u767D\u5E95"?"":t}${e==="\u86CB\u9762"?n.metal?"\u6212":"\u86CB\u9762":e}`}var Nu=`
float h31(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn3(vec3 x) {
  vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float rockH(vec3 p) {
  float v = vn3(p) * 0.5 + vn3(p * 2.13) * 0.25 + vn3(p * 4.7) * 0.14 + vn3(p * 11.3) * 0.08;
  // \u5C42\u7406 / \u88C2\u9699
  v += 0.1 * smoothstep(0.92, 1.0, vn3(p * vec3(0.7, 3.5, 0.7)));
  return v;
}
`;function ra({scale:n=6,bump:e=.35,rough:t=.86,wet:i=0,sparkle:s=0}={}){let r=new Ke({vertexColors:!0,roughness:t,metalness:0});return r.userData.u={uScale:{value:n},uBump:{value:e},uWet:{value:i},uSparkle:{value:s},uTime:{value:0}},r.onBeforeCompile=o=>{Object.assign(o.uniforms,r.userData.u),o.vertexShader=o.vertexShader.replace("#include <common>",`#include <common>
varying vec3 vRockP;`).replace("#include <begin_vertex>",`#include <begin_vertex>
vRockP = position;`),o.fragmentShader=o.fragmentShader.replace("#include <common>",`#include <common>
varying vec3 vRockP;
uniform float uScale; uniform float uBump; uniform float uWet; uniform float uSparkle; uniform float uTime;
${Nu}`).replace("#include <roughnessmap_fragment>",`
        float roughnessFactor = roughness;
        float hh = rockH(vRockP * uScale);
        roughnessFactor = clamp(roughness - uWet * smoothstep(0.45, 0.7, vn3(vRockP * uScale * 0.5)) * 0.5 - (hh - 0.5) * 0.25, 0.08, 1.0);
        diffuseColor.rgb *= 0.72 + 0.56 * hh;
      `).replace("#include <normal_fragment_maps>",`
        #include <normal_fragment_maps>
        {
          float H = rockH(vRockP * uScale) * uBump / uScale;
          vec3 vSigmaX = dFdx(-vViewPosition), vSigmaY = dFdy(-vViewPosition);
          vec3 vN = normal;
          vec3 R1 = cross(vSigmaY, vN), R2 = cross(vN, vSigmaX);
          float fDet = dot(vSigmaX, R1) * (gl_FrontFacing ? 1.0 : -1.0);
          vec3 vGrad = sign(fDet) * (dFdx(H) * R1 + dFdy(H) * R2);
          normal = normalize(abs(fDet) * vN - vGrad);
        }
      `).replace("#include <emissivemap_fragment>",`
        #include <emissivemap_fragment>
        if (uSparkle > 0.0) {
          // \u4E91\u6BCD / \u788E\u6676\u7684\u70B9\u72B6\u95EA\u5149\uFF1A\u53EA\u5728\u7279\u5B9A\u89C6\u89D2\u4EAE
          vec3 cellP = floor(vRockP * uScale * 9.0);
          float s = h31(cellP);
          vec3 dir = normalize(vec3(h31(cellP + 3.1), h31(cellP + 7.7), h31(cellP + 1.3)) - 0.5);
          float facing = pow(max(0.0, dot(normalize(normal + dir * 0.9), normalize(vViewPosition))), 60.0);
          totalEmissiveRadiance += vec3(1.0, 0.92, 0.8) * step(0.93, s) * facing * uSparkle;
        }
      `)},r}var xM={bangle:0,buckle:1,cabochon:2},vM=`
uniform int uShape;
float sdRoundBox2(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sdf(vec3 p) {
  if (uShape == 0) { vec2 q = vec2(length(p.xz) - 1.0, p.y); return length(q) - 0.17; }
  if (uShape == 1) { return sdRoundBox2(vec2(length(p.xz) - 0.66, p.y), vec2(0.34, 0.15), 0.13); }
  vec3 r = vec3(1.0, 0.5, 0.75);
  float k0 = length(p / r), k1 = length(p / (r * r));
  float e = k0 * (k0 - 1.0) / max(k1, 1e-4);
  return max(e, -p.y - 0.02);
}
vec3 sdfN(vec3 p) {
  const float h = 0.004;
  return normalize(vec3(sdf(p + vec3(h,0,0)) - sdf(p - vec3(h,0,0)), sdf(p + vec3(0,h,0)) - sdf(p - vec3(0,h,0)), sdf(p + vec3(0,0,h)) - sdf(p - vec3(0,0,h))));
}
vec2 polUV(vec3 p) { vec3 n = normalize(p + vec3(0.0, 1e-4, 0.0)); return vec2(atan(n.z, n.x) / 6.2831853 + 0.5, acos(clamp(n.y, -1.0, 1.0)) / 3.14159265); }
`;function Du(n,e){let t=n.getAttribute("position"),i=new Float32Array(t.count*3),s=new M;for(let r=0;r<t.count;r++){s.fromBufferAttribute(t,r);let o=e(s.clone());i[r*3]=o.x,i[r*3+1]=o.y,i[r*3+2]=o.z}return n.setAttribute("bpos",new Sn(i,3)),n}function _M(n){if(n==="bangle"){let r=new Ut(1,.17,48,180);return r.rotateX(Math.PI/2),Du(r,o=>{let a=Math.hypot(o.x,o.z)||1,l=a-1,c=o.y,h=Math.max(Math.abs(l),Math.abs(c))||1,d=l/h*.24,u=c/h*.24;return new M(o.x/a*(1+d),u,o.z/a*(1+d))})}if(n==="buckle"){let r=[],o=[.34,.15],a=.13,l=.66,c=[[l+o[0]-a,-o[1]+a,-Math.PI/2],[l+o[0]-a,o[1]-a,0],[l-o[0]+a,o[1]-a,Math.PI/2],[l-o[0]+a,-o[1]+a,Math.PI]];for(let[d,u,f]of c)for(let p=0;p<=10;p++){let v=f+p/10*Math.PI/2;r.push(new ce(d+Math.cos(v)*a,u+Math.sin(v)*a))}r.push(r[0].clone());let h=new Cr(r,160);return h.computeVertexNormals(),Du(h,d=>{let u=Math.hypot(d.x,d.z)||1,f=u>.66?1.08:.26;return new M(d.x/u*f,Math.sign(d.y||1)*.22,d.z/u*f)})}let e=[];for(let r=0;r<=40;r++){let o=r/40*Math.PI/2;e.push(new ce(Math.cos(o)*1,Math.sin(o)*.5))}e.reverse();let t=[new ce(1e-4,-.02),new ce(.995,-.02),...e.reverse().slice(0)],i=[];for(let r=0;r<=40;r++){let o=r/40*Math.PI/2;i.push(new ce(Math.cos(o),Math.sin(o)*.5))}let s=new Cr([new ce(1e-4,-.02),new ce(1,-.02),...i.slice(0,40),new ce(1e-4,.5)],120);return s.scale(1,1,.75),s.computeVertexNormals(),Du(s,r=>{let o=Math.max(Math.abs(r.x)/1.08,Math.abs(r.z)/.84)||1,a=r.y>0;return new M(r.x/o*(Math.hypot(r.x,r.z)>.02?1:0),a?.56:-.04,r.z/o*(Math.hypot(r.x,r.z)>.02?1:0))})}function yM(n,e,{kind:t="bangle",mm:i=33.7,toRough:s=new Ce,polish:r=0}={}){let o=Ic[e.hue],a=new Gi(new Uint8Array(512*4).fill(Math.round(r*255)),32,16,Nn);a.magFilter=Xt,a.minFilter=Xt,a.wrapS=Ei,a.needsUpdate=!0;let l=e.crack,c=new It({uniforms:{uEnv:{value:n.cubeColor||n.cube},uEnvI:{value:1.15},uRot:{value:new Ye},uCamObj:{value:new M},uToRough:{value:s.clone()},uShape:{value:xM[t]},uMm:{value:i},uLight:{value:1},uHue:{value:new M(...o.col)},uHueDeep:{value:new M(...o.deep)},uBody:{value:new M(...Lu(e.zhong))},uSigma:{value:$p(e.zhong)},uBlank:{value:0},uPolMap:{value:a},uCrack:{value:l?new ct(...l.n,l.d):new ct(0,1,0,99)},uCrackR:{value:l?l.r:0},uJ:{value:new ct(e.J.scale,e.J.thr,e.J.vein,e.J.warp)},uJ2:{value:new ct(e.J.cotton,e.zhong,e.J.seed,0)}},vertexShader:`
      attribute vec3 bpos;
      uniform float uBlank;
      varying vec3 vPos; varying vec3 vN;
      void main() {
        vec3 p = mix(position, bpos, uBlank);
        vPos = p; vN = normal;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
      }`,fragmentShader:`
      precision highp float;
      precision highp int;
      uniform samplerCube uEnv; uniform float uEnvI; uniform mat3 uRot; uniform vec3 uCamObj;
      uniform mat4 uToRough; uniform float uMm; uniform float uLight;
      uniform vec3 uHue; uniform vec3 uHueDeep; uniform vec3 uBody; uniform float uSigma; uniform float uBlank;
      uniform sampler2D uPolMap; uniform vec4 uCrack; uniform float uCrackR;
      varying vec3 vPos; varying vec3 vN;
      ${Iu}
      ${vM}
      vec3 env(vec3 d, float lod) { return textureLod(uEnv, normalize(uRot * d), lod).rgb * uEnvI; }
      vec3 jadeCol(vec3 pl, out float cot, out vec3 pr) {
        pr = (uToRough * vec4(pl, 1.0)).xyz;
        vec2 gc = jadeAt(pr);
        vec3 hue = mix(uHue, uHueDeep, smoothstep(0.45, 1.0, gc.x));
        vec3 alb = mix(uBody, hue, gc.x);
        alb = mix(alb, vec3(0.94, 0.94, 0.91), gc.y * 0.85);
        cot = gc.y;
        return alb;
      }
      void main() {
        vec3 V = normalize(vPos - uCamObj);
        vec3 N = normalize(vN);
        if (uBlank > 0.001) {
          vec3 fn = normalize(cross(dFdx(vPos), dFdy(vPos)));
          if (dot(fn, V) > 0.0) fn = -fn;
          N = normalize(mix(N, fn, uBlank));
        }
        float pol = texture2D(uPolMap, polUV(vPos)).r * (1.0 - uBlank);
        const float ior = 1.66;
        float F0 = 0.062;
        float cosi = clamp(-dot(V, N), 0.0, 1.0);
        float F = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
        vec3 refl = env(reflect(V, N), (1.0 - pol) * 6.0) * mix(0.2, 1.0, pol);
        vec3 d = refract(V, N, 1.0 / ior);
        // \u4F53\u5185\u6563\u5C04\u7684\u5149\u6E90\uFF1A\u4E24\u5904\u9AD8\u5EA6\u6A21\u7CCA\u7684\u73AF\u5883
        vec3 Ls = (env(vec3(0.0, 1.0, 0.0), 7.0) * 0.6 + env(d, 6.0) * 0.4 + env(-V, 6.5) * 0.35) * 1.1;
        float maxL = uShape == 2 ? 1.5 : (uShape == 1 ? 0.75 : 0.6);
        const int STEPS = 22;
        float ds = maxL / float(STEPS);
        float sMm = uSigma * uMm;
        vec3 T = vec3(1.0), L = vec3(0.0);
        vec3 p = vPos;
        bool out_ = false;
        float prevC = 0.0;
        for (int i = 0; i < STEPS; i++) {
          p += d * ds;
          if (sdf(p) > 0.0) { out_ = true; break; }
          float cot; vec3 pr;
          vec3 alb = jadeCol(p, cot, pr);
          float ss = sMm * (1.0 + cot * 7.0);
          vec3 sa = -log(max(alb, vec3(0.02))) * 0.1 * uMm * (1.0 - cot);
          L += T * (1.0 - exp(-ss * ds)) * alb * Ls;
          T *= exp(-(vec3(ss) + sa) * ds);
          // \u88C2\uFF1A\u6BDB\u6599\u7A7A\u95F4\u91CC\u7684\u4E00\u5F20\u5706\u5F62\u8584\u9762
          float c = dot(uCrack.xyz, pr) - uCrack.w;
          if (i > 0 && c * prevC < 0.0 && length(pr - uCrack.xyz * uCrack.w) < uCrackR) { L += T * Ls * 0.55; T *= 0.55; }
          prevC = c;
        }
        if (out_) {
          // \u56DE\u9000\u5230\u8868\u9762\u9644\u8FD1
          for (int k = 0; k < 4; k++) { float s = sdf(p); p -= d * s; }
          vec3 Ne = sdfN(p);
          vec3 o = refract(d, -Ne, ior);
          if (dot(o, o) < 1e-4) { o = reflect(d, -Ne); L += T * Ls * 0.35; }
          else L += T * env(o, 1.5 + (1.0 - pol) * 2.5);
        } else {
          L += T * Ls * 0.6;
        }
        vec3 col = refl * F + (1.0 - F) * L;
        // \u6CA1\u629B\u5149\uFF1A\u8868\u9762\u4E00\u5C42\u7070\u96FE
        col = mix(col, Ls * uBody * 0.75 + col * 0.35, (1.0 - pol) * 0.5);
        col *= uLight;
        gl_FragColor = vec4(col, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`});return c.userData.polTex=a,c}var ws=class{constructor(e,t,i){this.kind=i.kind,this.geo=_M(i.kind),this.mat=yM(e,t,i),this.mesh=new me(this.geo,this.mat),this.mesh.castShadow=!0,this.group=new Ze,this.group.add(this.mesh),this.pol=this.mat.userData.polTex.image.data,this.used=new Uint8Array(512);let s=this.geo.getAttribute("position"),r=new M;for(let o=0;o<s.count;o++){r.fromBufferAttribute(s,o).add(new M(0,1e-4,0)).normalize();let a=Math.atan2(r.z,r.x)/(Math.PI*2)+.5,l=Math.acos(Math.max(-1,Math.min(1,r.y)))/Math.PI;this.used[Math.min(15,Math.floor(l*16))*32+Math.floor(a*32)%32]=1}}update(e){this.mesh.updateWorldMatrix(!0,!1);let t=this.mesh.matrixWorld.clone().invert(),i=new M;e.getWorldPosition(i),this.mat.uniforms.uCamObj.value.copy(i.applyMatrix4(t));let s=this.mesh.matrixWorld.elements,r=Math.hypot(s[0],s[1],s[2])||1,o=Math.hypot(s[4],s[5],s[6])||1,a=Math.hypot(s[8],s[9],s[10])||1;this.mat.uniforms.uRot.value.set(s[0]/r,s[4]/o,s[8]/a,s[1]/r,s[5]/o,s[9]/a,s[2]/r,s[6]/o,s[10]/a)}rubDir(e,t,i=.12){let s=Math.atan2(e.z,e.x)/(Math.PI*2)+.5,r=Math.acos(Math.max(-1,Math.min(1,e.y)))/Math.PI,o=this.pol,a=0;for(let l=0;l<16;l++)for(let c=0;c<32;c++){let h=Math.abs((c+.5)/32-s);h=Math.min(h,1-h);let d=Math.abs((l+.5)/16-r),u=Math.hypot(h*Math.max(.2,Math.sin(r*Math.PI))*2,d);if(u>i)continue;let f=(l*32+c)*4,p=Math.min(255,o[f]+t*255*(1-u/i));p!==o[f]&&(o[f]=p,a++)}return a&&(this.mat.userData.polTex.needsUpdate=!0),a}setPolish(e){this.pol.fill(Math.round(e*255)),this.mat.userData.polTex.needsUpdate=!0}polish(){let e=0,t=0;for(let i=0;i<512;i++)this.used[i]&&(e+=this.pol[i*4],t++);return t?e/t/255:0}dispose(){this.geo.dispose(),this.mat.dispose(),this.mat.userData.polTex.dispose()}};function $r(n){let e=Ic[n.hue],t=new Ke({vertexColors:!0,roughness:.85,metalness:0}),i={uJ:{value:new ct(n.J.scale,n.J.thr,n.J.vein,n.J.warp)},uJ2:{value:new ct(n.J.cotton,n.zhong,n.J.seed,0)},uHue:{value:new M(...e.col)},uHueDeep:{value:new M(...e.deep)},uBody:{value:new M(...Lu(n.zhong))},uTorch:{value:new ct(0,0,0,0)},uSonghua:{value:n.songhua?1:0},uMang:{value:n.mang?1:0},uMangAxis:{value:new M(.3,1,.2).normalize()},uRind:{value:new M(...ns[n.rind].col)},uCrack:{value:n.crack?new ct(...n.crack.n,n.crack.d):new ct(0,1,0,99)},uCrackR:{value:n.crack?n.crack.r:0}};return t.userData.u=i,t.onBeforeCompile=s=>{Object.assign(s.uniforms,i),s.vertexShader=s.vertexShader.replace("#include <common>",`#include <common>
attribute float aux;
varying float vAux;
varying vec3 vRP;`).replace("#include <begin_vertex>",`#include <begin_vertex>
vAux = aux; vRP = position;`),s.fragmentShader=s.fragmentShader.replace("#include <common>",`#include <common>
        varying float vAux; varying vec3 vRP;
        uniform vec3 uHue; uniform vec3 uHueDeep; uniform vec3 uBody; uniform vec4 uTorch;
        uniform float uSonghua; uniform float uMang; uniform vec3 uMangAxis; uniform vec3 uRind; uniform vec4 uCrack; uniform float uCrackR;
        ${Iu}
        ${Nu}
        vec3 jadeSurf(vec3 p, out float cot) {
          vec2 gc = jadeAt(p);
          vec3 hue = mix(uHue, uHueDeep, smoothstep(0.45, 1.0, gc.x));
          vec3 alb = mix(uBody, hue, gc.x);
          cot = gc.y;
          return mix(alb, vec3(0.92, 0.92, 0.89), gc.y * 0.85);
        }
      `).replace("#include <color_fragment>",`#include <color_fragment>
        float inner = smoothstep(0.35, 0.65, vAux);
        float zz = uJ2.y;
        float cot;
        vec3 jc = jadeSurf(vRP, cot);
        // \u88C2\u5728\u5207\u9762\u4E0A\u662F\u4E00\u6761\u767D\u7EBF
        float cd = abs(dot(uCrack.xyz, vRP) - uCrack.w);
        float crackLine = (1.0 - smoothstep(0.0, 0.012, cd)) * step(length(vRP - uCrack.xyz * uCrack.w), uCrackR);
        jc = mix(jc, vec3(0.95), crackLine * 0.9);
        // \u900F\u7684\u6599\u53CD\u5C04\u7387\u4F4E\uFF08\u5149\u90FD\u8FDB\u53BB\u4E86\uFF09\uFF0C\u5207\u9762\u663E\u5F97"\u6DF1"\u800C"\u6DA6"\uFF1B\u79CD\u5AE9\u53D1\u767D\u53D1\u5E72
        vec3 jDiff = mix(pow(jc, vec3(1.6)), jc, 1.0 - zz) * mix(0.9, 0.3, zz);
        // \u76AE\u58F3\uFF1A\u7802\u7C92 + \u660E\u6697\u6591\u9A73 + \u677E\u82B1\uFF08\u76AE\u4E0B\u6709\u7EFF\u5904\u7684\u4E00\u7C07\u7C07\u7EFF\u70B9\uFF09+ \u87D2\u5E26
        float rn = rockH(vRP * 7.0);
        float grain = jn(vRP * 70.0, 3u) * 0.5 + 0.5;
        vec3 rind = uRind * (0.5 + 0.62 * rn) * (0.8 + 0.4 * grain);
        float g0 = jadeAt(vRP * 0.97).x;
        float clump = smoothstep(0.05, 0.45, jn(vRP * 5.0, 41u));
        float dots = smoothstep(0.42, 0.62, jn(vRP * 36.0, 57u));
        float speck = dots * clump * smoothstep(0.25, 0.65, g0) * uSonghua;
        rind = mix(rind, vec3(0.12, 0.26, 0.1), speck * 0.85);
        float band = (1.0 - smoothstep(0.05, 0.14, abs(dot(normalize(vRP), uMangAxis) + 0.06 * jn(vRP * 4.0, 9u)))) * uMang;
        rind = mix(rind, rind * vec3(0.66, 0.64, 0.58), band * 0.9);
        diffuseColor.rgb = mix(rind * vColor.rgb, jDiff, inner);
      `).replace("#include <roughnessmap_fragment>",`
        float roughnessFactor = mix(0.9 - 0.12 * band, 0.16, inner);
      `).replace("#include <normal_fragment_maps>",`
        #include <normal_fragment_maps>
        {
          float Hh = (rockH(vRP * 14.0) * 0.022 + (jn(vRP * 40.0, 3u)) * 0.0006) * (1.0 - inner);
          vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition);
          vec3 vN = normal;
          vec3 R1 = cross(sy, vN), R2 = cross(vN, sx);
          float fDet = dot(sx, R1) * (gl_FrontFacing ? 1.0 : -1.0);
          vec3 vGrad = sign(fDet) * (dFdx(Hh) * R1 + dFdy(Hh) * R2);
          normal = normalize(abs(fDet) * vN - vGrad);
        }
      `).replace("#include <emissivemap_fragment>",`#include <emissivemap_fragment>
        // \u6C34\u5934\uFF1A\u5149\u8FDB\u5165\u4F53\u5185\u6563\u5F00\u518D\u51FA\u6765\uFF0C\u597D\u79CD\u7684\u5207\u9762"\u8D77\u5149"
        totalEmissiveRadiance += jc * inner * zz * zz * 0.14;
        // \u6253\u706F\uFF1A\u5F3A\u5149\u624B\u7535\u8D34\u7740\u77F3\u5934\u3002\u79CD\u8D8A\u8001\u5149\u6655\u8D8A\u5927\uFF1B\u9694\u7740\u76AE\u4E5F\u80FD\u900F\u51FA\u4E00\u5708\u6599\u7684\u989C\u8272\uFF08\u8FD9\u5C31\u662F\u770B\u76AE\u6253\u706F\uFF09
        if (uTorch.w > 0.0) {
          float dist = length(vRP - uTorch.xyz);
          float k = mix(15.0, 2.0, zz);
          float glow = exp(-dist * k) * uTorch.w;
          totalEmissiveRadiance += jc * glow * mix(0.3, 3.0, inner) * (0.4 + 0.6 * zz);
          totalEmissiveRadiance += vec3(1.0, 0.97, 0.9) * exp(-dist * 40.0) * uTorch.w * 0.9;
        }
      `)},t}var Fu=.1;function Zp(n,e,t,i){let s=n.rough;return{id:"p"+Date.now().toString(36),date:new Date().toISOString().slice(0,10),look:{species:s.species,sat:s.sat,clarity:s.clarity,seed:s.seed,rare:s.rare||null,crack:n.crackLocal||null},planes:na(e),polish:(n.polishArr||e.map(()=>n.polish??1)).map(r=>+(+r).toFixed(2)),mm:+n.facet.mmPerUnit.toFixed(4),kind:n.piece?n.piece.kind:"loose",metal:n.piece?n.piece.metal:null,prongs:n.piece?n.piece.prongs:4,engrave:i?i+"\u73E0\u5B9D":"",grade:t.grade,unique:t.unique,value:t.value,carat:+n.facet.carat.toFixed(2),words:t.words,text:t.text,name:""}}function oa(n,e,{prongsT:t=1}={}){if(e.jade)return SM(n,e);let i=Eu(e.planes,M),s=e.look,r=new Rn(n.env,{species:s.species,sat:s.sat,clarity:s.clarity,seed:s.seed,planes:i});r.setClarity(s.clarity,s.seed,1),s.rare==="galaxy"&&r.setGalaxy(s.seed,1),s.crack&&r.addCrack(new M(...s.crack.n),new M(...s.crack.c),s.crack.r),e.polish&&e.polish.length===i.length&&(r.polish=e.polish.slice(),r.uploadPlanes());let o=new Ze;o.scale.setScalar(Fu);let a=null;return r.group.scale.setScalar(e.mm),e.kind&&e.kind!=="loose"?(a=Pc(n.env,{kind:e.kind,metal:e.metal,planes:i,gemScaleMM:e.mm,prongs:e.prongs||4,engrave:e.engrave||""}),a.setProngs(t),a.group.traverse(l=>{l.isMesh&&(l.castShadow=!0)}),a.gemGroup.add(r.group),o.add(a.group)):(r.group.rotation.x=.5,o.add(r.group)),{group:o,gem:r,jw:a,data:e,update(l){r.update(l)},dispose(){r.dispose(),a&&a.dispose()}}}var MM={bangle:1.17,buckle:1,cabochon:1};function jp(n,e,t){let i=n.jade,s=n.pick.kind;return{id:"j"+Date.now().toString(36),date:new Date().toISOString().slice(0,10),jade:{zhong:i.zhong,hue:i.hue,J:i.J,crack:i.crack,seed:i.seed,rind:i.rind},M:n.pick.M.map(r=>+r.toFixed(5)),kind:s,metal:s==="cabochon"?"gold":null,polish:+(n.jpolish??1).toFixed(2),engrave:t?t+"\u73E0\u5B9D":"",grade:e.grade,unique:e.unique,value:e.value,carat:0,words:e.words,text:e.text,name:""}}function Uu(n){return n.jade?{bangle:.3,buckle:.3,cabochon:.17}[n.kind]:n.kind==="ring"?.27:n.kind==="pendant"?.42:.25/(n.mm*.1)}function Kp(n){return n.jade?{bangle:-.12,buckle:-.12,cabochon:-.05}[n.kind]:n.kind==="ring"?-.12:n.kind==="pendant"?-.05:0}function Fc(n){if(n.jade){let e=n.kind==="bangle"?"\u5708\u53E3 56 mm":n.kind==="buckle"?"\u76F4\u5F84 40 mm":"18 \xD7 13.5 mm";return{meta:`${{bangle:"\u624B\u956F",buckle:"\u5E73\u5B89\u6263",cabochon:"\u86CB\u9762\u6212"}[n.kind]} \xB7 ${e}`,facts:[["\u79CD\u6C34",n.words.zhong],["\u989C\u8272",n.words.color],["\u51C0\u5EA6",n.words.clean],["\u5DE5\u827A",n.words.work]]}}return{meta:`${n.carat.toFixed(2)} ct`,facts:[["\u989C\u8272",n.words.color],["\u51C0\u5EA6",n.words.clarity.split(" ")[0]],["\u5207\u5DE5",n.words.cut],["\u629B\u5149",n.words.polish]]}}function bM(){let n=[];for(let s=0;s<=48;s++){let r=s/48*Math.PI*2;n.push(new M(0,Math.sin(r)*.45*.5,.66+Math.cos(r)*.45))}let e=new fs(new Xi(n,!0),64,.035,8,!0),t=new fs(new Xi([new M(0,0,1.1),new M(.05,.02,1.35),new M(-.04,0,1.7),new M(.02,0,2.3)]),24,.03,8,!1),i=t.clone();return i.translate(.07,0,0),[e,t,i]}function SM(n,e){let t=e.kind,i=new ws(n.env,e.jade,{kind:t,mm:Cn[t].mm,toRough:new Ce().fromArray(e.M),polish:e.polish??1}),s=new Ze,r=new Ze;r.scale.setScalar(1/MM[t]),t!=="cabochon"&&(r.rotation.x=-Math.PI/2),r.add(i.group);let o=[];if(t==="buckle"){let a=new Ke({color:10097688,roughness:.62,metalness:0});for(let l of bM()){let c=new me(l,a);c.castShadow=!0,i.group.add(c),o.push(l)}o.push(a)}if(t==="cabochon"){let a=new Ke({color:15319674,metalness:1,roughness:.2,envMap:n.env.metal,envMapIntensity:.95}),l=new Ut(1,.07,12,96);l.rotateX(Math.PI/2),l.scale(1,1,.75),l.translate(0,.02,0);let c=new bt(1,.86,.22,64,1,!0);c.scale(1,1,.75),c.translate(0,-.1,0);let h=new Ut(1.05,.09,12,96,Math.PI*1.7);h.rotateZ(-Math.PI/2-Math.PI*.85),h.translate(0,-1.2,0);for(let d of[l,c,h]){let u=new me(d,a);u.castShadow=!0,i.group.add(u),o.push(d)}a.side=wn,o.push(a)}return s.add(r),{group:s,gem:{mat:i.mat},jw:null,data:e,jade:i,update(a){i.update(a)},dispose(){i.dispose(),o.forEach(a=>a.dispose())}}}function Pn(n,{fov:e=36,cam:t=[0,2.2,8.6],look:i=[0,0,0],floorY:s=-1.4,floor:r="leather",keyPos:o=[-3.2,6.5,3.5],keyI:a=70,rimI:l=1.2,bg:c=null,shadowR:h=1.6}={}){let d=new un;d.background=c||Qi([[0,"#0b0908"],[.55,"#080605"],[1,"#040303"]],4,512,[{x:.5,y:.5,r:.5,color:"rgba(72,56,42,0.28)"}]);let u=new St(e,n.w/n.h,.05,80);u.position.set(...t);let f=new M(...i);u.lookAt(f),d.add(new ci(9075304,722951,.22));let p=new hi(16770756,a,30,.55,.75,1.4);p.position.set(...o),p.target.position.set(i[0],i[1]-.3,i[2]),p.castShadow=!0,p.shadow.mapSize.set(1024,1024),p.shadow.bias=-4e-4,p.shadow.normalBias=.03,p.shadow.camera.near=2,p.shadow.camera.far=20,d.add(p,p.target);let v=new Zn(10335446,l);v.position.set(4,2.5,-5),d.add(v);let g=new Zn(16766632,.25);g.position.set(3,1,6),d.add(g);let m=null;if(r){let T=r==="wood"?Vr("#2c1b10",[2,2]):Fp("#22160f",[3,3]);m=new me(new Xs(9,64),new Ke({map:T,roughness:.78,metalness:0})),m.rotation.x=-Math.PI/2,m.position.y=s,m.receiveShadow=!0,d.add(m);let y=new me(new Po(3.2,9.2,64,1),new It({transparent:!0,depthWrite:!1,vertexShader:"varying vec2 vP; void main(){ vP = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }",fragmentShader:"varying vec2 vP; void main(){ float r = length(vP); gl_FragColor = vec4(0.012,0.01,0.009, smoothstep(3.2, 7.5, r)); }"}));y.rotation.x=-Math.PI/2,y.position.y=s+.002,d.add(y)}let _=Qo(h,.55);return _.position.y=s+.004,d.add(_),{scene:d,camera:u,target:f,key:p,rim:v,fill:g,floor:m,shadow:_,resize(T,y){u.aspect=T/y,u.updateProjectionMatrix()}}}var xn=class{constructor(e,{yaw:t=0,pitch:i=.35,minP:s=-1.2,maxP:r=1.2,auto:o=0}={}){this.obj=e,this.yaw=t,this.pitch=i,this.minP=s,this.maxP=r,this.vy=0,this.vp=0,this.auto=o,this.drag=!1}start(){this.drag=!0,this.vy=0,this.vp=0}move(e,t){this.yaw+=e*.011,this.pitch=Math.max(this.minP,Math.min(this.maxP,this.pitch+t*.009)),this.vy=e*.011*60,this.vp=t*.009*60}end(){this.drag=!1}update(e){if(!this.drag){this.yaw+=this.vy*e,this.pitch=Math.max(this.minP,Math.min(this.maxP,this.pitch+this.vp*e));let t=Math.exp(-e*3.2);this.vy*=t,this.vp*=t,this.yaw+=this.auto*e}this.obj.rotation.set(this.pitch,this.yaw,0,"XYZ")}};var Qp=[["amethyst",26],["aquamarine",20],["emerald",13],["ruby",11],["sapphire",11],["demantoid",8],["diamond",11]],Ou={geode:[.42,.38,.34],pegmatite:[.56,.52,.47],schist:[.33,.33,.3],marble:[.62,.6,.56],serpentine:[.3,.34,.28],kimberlite:[.26,.28,.27]},Uc={geode:[.5,.46,.42],pegmatite:[.72,.66,.58],schist:[.36,.38,.34],marble:[.8,.78,.74],serpentine:[.32,.42,.32],kimberlite:[.22,.26,.26]};function Ts(n,{force:e=null}={}){let t=Bn(n),i=e;if(!i){let a=Qp.reduce((c,h)=>c+h[1],0),l=t()*a;for(let[c,h]of Qp)if((l-=h)<=0){i=c;break}}let s=Tt[i],r=i==="diamond"?Math.pow(t(),1.4)*.65:.55+t()*.75,o=Math.pow(t(),1.7)*(i==="emerald"?.95:.7);return{id:"r"+n.toString(36),seed:n,species:i,habit:s.habit,matrix:s.matrix,size:.62+t()*.38,lump:1+t()*.35,sat:r,clarity:o,rare:t()<.06?"galaxy":null}}function Bu(n){return Ou[n.matrix]||[.45,.42,.38]}function em(n){let e=Bu(n);return`rgb(${Math.round(e[0]*200)},${Math.round(e[1]*190)},${Math.round(e[2]*180)})`}var Oc=null;function EM(){if(Oc)return Oc;let n=document.createElement("canvas");n.width=n.height=64;let e=n.getContext("2d"),t=e.createRadialGradient(32,32,0,32,32,32);return t.addColorStop(0,"rgba(255,255,255,1)"),t.addColorStop(.35,"rgba(255,255,255,0.55)"),t.addColorStop(1,"rgba(255,255,255,0)"),e.fillStyle=t,e.fillRect(0,0,64,64),Oc=new Yn(n),Oc}var ir=class{constructor(e,{max:t=80,size:i=.12,color:s=7036757,floorY:r=-10,mat:o=null}={}){let a=new To(i,0);this.mat=o||new Ke({color:s,roughness:.9,flatShading:!0}),this.mesh=new Ws(a,this.mat,t),this.mesh.castShadow=!0,this.mesh.instanceMatrix.setUsage(Zh),this.mesh.frustumCulled=!1,this.mesh.instanceColor===null&&(this.mesh.instanceColor=new Gs(new Float32Array(t*3),3)),e.add(this.mesh),this.max=t,this.floorY=r,this.p=new Float32Array(t*3),this.v=new Float32Array(t*3),this.r=new Float32Array(t*3),this.w=new Float32Array(t*3),this.life=new Float32Array(t),this.s=new Float32Array(t),this.next=0,this.m4=new Ce,this.q=new Pt,this.e=new Gt,this.sc=new M,this.pos=new M,this.col=new Ne;for(let l=0;l<t;l++)this.m4.makeScale(0,0,0),this.mesh.setMatrixAt(l,this.m4)}burst(e,t,{speed:i=3,up:s=2,dir:r=null,scale:o=1,color:a=null,spread:l=1}={}){for(let c=0;c<t;c++){let h=this.next;this.next=(this.next+1)%this.max,this.p[h*3]=e.x,this.p[h*3+1]=e.y,this.p[h*3+2]=e.z;let d=(Math.random()-.5)*2*l,u=Math.random()*s,f=(Math.random()-.5)*2*l,p=i*(.4+Math.random()*.8);this.v[h*3]=(r?r.x*p:0)+d*p*.6,this.v[h*3+1]=(r?r.y*p:0)+u,this.v[h*3+2]=(r?r.z*p:0)+f*p*.6;for(let v=0;v<3;v++)this.r[h*3+v]=Math.random()*6,this.w[h*3+v]=(Math.random()-.5)*14;this.life[h]=2.2+Math.random(),this.s[h]=o*(.4+Math.random()*.9),a?(this.col.set(a).multiplyScalar(.7+Math.random()*.5),this.mesh.setColorAt(h,this.col)):(this.col.setRGB(1,1,1).multiplyScalar(.75+Math.random()*.4),this.mesh.setColorAt(h,this.col))}this.mesh.instanceColor.needsUpdate=!0}update(e){for(let t=0;t<this.max;t++){if(this.life[t]<=0)continue;this.life[t]-=e;let i=t*3;if(this.v[i+1]-=9.8*e,this.p[i]+=this.v[i]*e,this.p[i+1]+=this.v[i+1]*e,this.p[i+2]+=this.v[i+2]*e,this.p[i+1]<this.floorY){this.p[i+1]=this.floorY,this.v[i+1]*=-.3,this.v[i]*=.6,this.v[i+2]*=.6;for(let r=0;r<3;r++)this.w[i+r]*=.5}for(let r=0;r<3;r++)this.r[i+r]+=this.w[i+r]*e;let s=this.s[t]*Math.min(1,this.life[t]*2);this.e.set(this.r[i],this.r[i+1],this.r[i+2]),this.q.setFromEuler(this.e),this.m4.compose(this.pos.set(this.p[i],this.p[i+1],this.p[i+2]),this.q,this.sc.set(s,s,s)),this.mesh.setMatrixAt(t,this.m4)}this.mesh.instanceMatrix.needsUpdate=!0}},kt=class{constructor(e,{max:t=200,size:i=.5,color:s=12101264,additive:r=!1,gravity:o=0,drag:a=1.2,opacity:l=.5}={}){this.max=t,this.gravity=o,this.drag=a;let c=new ut;this.pos=new Float32Array(t*3),this.vel=new Float32Array(t*3),this.life=new Float32Array(t),this.maxLife=new Float32Array(t),this.alpha=new Float32Array(t),c.setAttribute("position",new Sn(this.pos,3)),c.setAttribute("alpha",new Sn(this.alpha,1)),this.mat=new It({uniforms:{uTex:{value:EM()},uColor:{value:new Ne(s)},uSize:{value:i},uOpacity:{value:l},uScale:{value:400}},vertexShader:`attribute float alpha; varying float vA; uniform float uSize; uniform float uScale;
        void main(){ vA = alpha; vec4 mv = modelViewMatrix * vec4(position,1.0); gl_PointSize = uSize * uScale / -mv.z * (0.6 + 0.6 * (1.0 - alpha)); gl_Position = projectionMatrix * mv; }`,fragmentShader:`uniform sampler2D uTex; uniform vec3 uColor; uniform float uOpacity; varying float vA;
        void main(){ vec4 t = texture2D(uTex, gl_PointCoord); gl_FragColor = vec4(uColor, t.a * vA * uOpacity); }`,transparent:!0,depthWrite:!1,blending:r?Ci:vs}),this.points=new bo(c,this.mat),this.points.frustumCulled=!1,this.next=0,e.add(this.points)}emit(e,t,{speed:i=1,up:s=.5,life:r=1.2,dir:o=null,spread:a=1}={}){for(let l=0;l<t;l++){let c=this.next;this.next=(this.next+1)%this.max;let h=c*3;this.pos[h]=e.x+(Math.random()-.5)*.1,this.pos[h+1]=e.y+(Math.random()-.5)*.1,this.pos[h+2]=e.z+(Math.random()-.5)*.1;let d=i*(.3+Math.random());this.vel[h]=(o?o.x:0)*d+(Math.random()-.5)*d*a,this.vel[h+1]=(o?o.y:0)*d+(Math.random()-.3)*d*a*.6+s,this.vel[h+2]=(o?o.z:0)*d+(Math.random()-.5)*d*a,this.life[c]=this.maxLife[c]=r*(.6+Math.random()*.8)}}update(e){let t=Math.exp(-this.drag*e);for(let i=0;i<this.max;i++){let s=i*3;if(this.life[i]<=0){this.alpha[i]=0;continue}this.life[i]-=e,this.vel[s]*=t,this.vel[s+1]=this.vel[s+1]*t-this.gravity*e,this.vel[s+2]*=t,this.pos[s]+=this.vel[s]*e,this.pos[s+1]+=this.vel[s+1]*e,this.pos[s+2]+=this.vel[s+2]*e;let r=this.life[i]/this.maxLife[i];this.alpha[i]=Math.max(0,Math.min(1,r*1.6))*Math.min(1,(1-r)*8)}this.points.geometry.attributes.position.needsUpdate=!0,this.points.geometry.attributes.alpha.needsUpdate=!0}};function As(n,e,t,i){let s=n*374761393+e*668265263+t*2147483647+i*1442695041|0;return s=(s^s>>>13)*1274126177|0,s=s^s>>>16,(s>>>0)/4294967296}var ku=n=>n*n*(3-2*n);function _i(n,e,t,i=0){let s=Math.floor(n),r=Math.floor(e),o=Math.floor(t),a=ku(n-s),l=ku(e-r),c=ku(t-o),h=(d,u,f)=>d+(u-d)*f;return h(h(h(As(s,r,o,i),As(s+1,r,o,i),a),h(As(s,r+1,o,i),As(s+1,r+1,o,i),a),l),h(h(As(s,r,o+1,i),As(s+1,r,o+1,i),a),h(As(s,r+1,o+1,i),As(s+1,r+1,o+1,i),a),l),c)*2-1}function vn(n,e,t,i=4,s=0){let r=.5,o=1,a=0;for(let l=0;l<i;l++)a+=r*_i(n*o,e*o,t*o,s+l*17),r*=.5,o*=2.03;return a}var Rs=class n{constructor(e,t,i,s,r){this.nx=e,this.ny=t,this.nz=i,this.cell=s,this.origin=r.clone(),this.d=new Float32Array(e*t*i),this.m=new Uint8Array(e*t*i)}idx(e,t,i){return e+this.nx*(t+this.ny*i)}clone(){let e=new n(this.nx,this.ny,this.nz,this.cell,this.origin);return e.d.set(this.d),e.m.set(this.m),e}clipPlane(e,t,i=!0){let s=new M;for(let r=0;r<this.nz;r++)for(let o=0;o<this.ny;o++)for(let a=0;a<this.nx;a++){this.pos(a,o,r,s);let l=(t-e.dot(s))*(i?1:-1),c=this.idx(a,o,r);l*4<this.d[c]&&(this.d[c]=l*4)}}pos(e,t,i,s=new M){return s.set(this.origin.x+e*this.cell,this.origin.y+t*this.cell,this.origin.z+i*this.cell)}fill(e){let t=new M;for(let i=0;i<this.nz;i++)for(let s=0;s<this.ny;s++)for(let r=0;r<this.nx;r++){this.pos(r,s,i,t);let o=e(t.x,t.y,t.z,r,s,i),a=this.idx(r,s,i);this.d[a]=o.d,this.m[a]=o.m||0}for(let i=0;i<this.nz;i++)for(let s=0;s<this.ny;s++)for(let r=0;r<this.nx;r++)(r===0||s===0||i===0||r===this.nx-1||s===this.ny-1||i===this.nz-1)&&(this.d[this.idx(r,s,i)]=Math.min(this.d[this.idx(r,s,i)],-1))}sample(e,t,i){let s=(e-this.origin.x)/this.cell,r=(t-this.origin.y)/this.cell,o=(i-this.origin.z)/this.cell;if(s<0||r<0||o<0||s>=this.nx-1||r>=this.ny-1||o>=this.nz-1)return-1;let a=Math.floor(s),l=Math.floor(r),c=Math.floor(o),h=s-a,d=r-l,u=o-c,f=this.d,p=(g,m,_)=>f[this.idx(g,m,_)],v=(g,m,_)=>g+(m-g)*_;return v(v(v(p(a,l,c),p(a+1,l,c),h),v(p(a,l+1,c),p(a+1,l+1,c),h),d),v(v(p(a,l,c+1),p(a+1,l,c+1),h),v(p(a,l+1,c+1),p(a+1,l+1,c+1),h),d),u)}carve(e,t,i=1,s=0,r=null){let o=t/this.cell,a=(e.x-this.origin.x)/this.cell,l=(e.y-this.origin.y)/this.cell,c=(e.z-this.origin.z)/this.cell,h=Math.max(1,Math.floor(a-o-1)),d=Math.min(this.nx-2,Math.ceil(a+o+1)),u=Math.max(1,Math.floor(l-o-1)),f=Math.min(this.ny-2,Math.ceil(l+o+1)),p=Math.max(1,Math.floor(c-o-1)),v=Math.min(this.nz-2,Math.ceil(c+o+1)),g=0,m=new M;for(let _=p;_<=v;_++)for(let T=u;T<=f;T++)for(let y=h;y<=d;y++){let A=y-a,w=T-l,x=_-c,b=Math.sqrt(A*A+w*w+x*x),L=_i(y*.55,T*.55,_*.55,s)*.35*o,P=(o+L-b)/Math.max(.6,o*.35);if(P<=0)continue;let U=this.idx(y,T,_);if(r&&(this.pos(y,T,_,m),r(m.x,m.y,m.z)))continue;let k=this.d[U],W=Math.min(k,k-Math.min(1,P)*i*1.6);k>0&&(g+=Math.min(k,k-W)),this.d[U]=W}return g}},zu=[[0,0,0],[.6,0,0],[-.6,0,0],[0,.6,0],[0,-.6,0],[.4,.4,.3],[-.4,-.4,.3]];function Cs(n,e,{ao:t=0,aoR:i=.5,aux:s=null}={}){let{nx:r,ny:o,nz:a,d:l}=n,c=new Int32Array(r*o*a).fill(-1),h=[],d=[],u=[],f=[],p=[],v=new M,g=[[0,0,0],[1,0,0],[0,1,0],[1,1,0],[0,0,1],[1,0,1],[0,1,1],[1,1,1]],m=[[0,1],[2,3],[4,5],[6,7],[0,2],[1,3],[4,6],[5,7],[0,4],[1,5],[2,6],[3,7]],_=new Float32Array(8),T=n.cell;for(let w=0;w<a-1;w++)for(let x=0;x<o-1;x++)for(let b=0;b<r-1;b++){let L=0;for(let Ie=0;Ie<8;Ie++){let ge=g[Ie],We=l[n.idx(b+ge[0],x+ge[1],w+ge[2])];_[Ie]=We,We>0&&(L|=1<<Ie)}if(L===0||L===255)continue;let P=0,U=0,k=0,W=0;for(let[Ie,ge]of m){let We=_[Ie],Rt=_[ge];if(We>0==Rt>0)continue;let Ve=We/(We-Rt),at=g[Ie],gt=g[ge];P+=at[0]+(gt[0]-at[0])*Ve,U+=at[1]+(gt[1]-at[1])*Ve,k+=at[2]+(gt[2]-at[2])*Ve,W++}let I=n.origin.x+(b+P/W)*T,X=n.origin.y+(x+U/W)*T,J=n.origin.z+(w+k/W)*T;c[n.idx(b,x,w)]=h.length/3,h.push(I,X,J);let q=T*.7,re=n.sample(I+q,X,J)-n.sample(I-q,X,J),Z=n.sample(I,X+q,J)-n.sample(I,X-q,J),ne=n.sample(I,X,J+q)-n.sample(I,X,J-q);v.set(-re,-Z,-ne).normalize(),u.push(v.x,v.y,v.z);let oe=0,Le=-1e9;for(let Ie=0;Ie<8;Ie++)_[Ie]>Le&&(Le=_[Ie],oe=Ie);let Ge=g[oe],Q=n.m[n.idx(b+Ge[0],x+Ge[1],w+Ge[2])],we=e(I,X,J,Q);s&&p.push(s(Q,I,X,J));let De=1;if(t>0){let Ie=0;for(let ge=0;ge<zu.length;ge++){let We=zu[ge],Rt=v.x*.8+We[0],Ve=v.y*.8+We[1],at=v.z*.8+We[2],gt=Math.hypot(Rt,Ve,at)||1;for(let nt of[.45,1]){let en=n.sample(I+Rt/gt*i*nt,X+Ve/gt*i*nt,J+at/gt*i*nt);Ie+=Math.max(0,Math.min(1,en*1.5+.5))*(nt<.5?.6:.4)}}Ie/=zu.length,De=1-t*Math.min(1,Ie*1.6)}d.push(we[0]*De,we[1]*De,we[2]*De)}for(let w=1;w<a-1;w++)for(let x=1;x<o-1;x++)for(let b=1;b<r-1;b++){let L=l[n.idx(b,x,w)]>0;if(b<r-1){let P=l[n.idx(b+1,x,w)]>0;L!==P&&y(c[n.idx(b,x-1,w-1)],c[n.idx(b,x,w-1)],c[n.idx(b,x,w)],c[n.idx(b,x-1,w)],L)}if(x<o-1){let P=l[n.idx(b,x+1,w)]>0;L!==P&&y(c[n.idx(b-1,x,w-1)],c[n.idx(b-1,x,w)],c[n.idx(b,x,w)],c[n.idx(b,x,w-1)],L)}if(w<a-1){let P=l[n.idx(b,x,w+1)]>0;L!==P&&y(c[n.idx(b-1,x-1,w)],c[n.idx(b,x-1,w)],c[n.idx(b,x,w)],c[n.idx(b-1,x,w)],L)}}function y(w,x,b,L){if(w<0||x<0||b<0||L<0)return;let P=h[w*3],U=h[w*3+1],k=h[w*3+2],W=h[x*3]-P,I=h[x*3+1]-U,X=h[x*3+2]-k,J=h[b*3]-P,q=h[b*3+1]-U,re=h[b*3+2]-k,Z=I*re-X*q,ne=X*J-W*re,oe=W*q-I*J,Le=u[w*3]+u[b*3],Ge=u[w*3+1]+u[b*3+1],Q=u[w*3+2]+u[b*3+2];Z*Le+ne*Ge+oe*Q>=0?f.push(w,x,b,w,b,L):f.push(w,b,x,w,L,b)}let A=new ut;return A.setAttribute("position",new ze(h,3)),A.setAttribute("normal",new ze(u,3)),A.setAttribute("color",new ze(d,3)),s&&A.setAttribute("aux",new ze(p,1)),A.setIndex(f),A.computeBoundingSphere(),A}var Ps=8,D=null,wM={hammer:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M6 26l11-11"/><path d="M14 8l6-3 7 7-3 6z" fill="currentColor" fill-opacity=".18"/></svg>',burr:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M5 27l10-10"/><circle cx="20" cy="12" r="5" fill="currentColor" fill-opacity=".18"/><path d="M17 9l6 6M20 7v10M15 12h10"/></svg>',light:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M12 22h8v4h-8z"/><path d="M11 20c-3-2-4-5-4-8a9 9 0 0118 0c0 3-1 6-4 8z" fill="currentColor" fill-opacity=".18"/><path d="M16 2v-1M4 6l-1-1M28 6l1-1"/></svg>'};function TM(n){let e=Bn(n.seed*13+1),t=Xr(n.habit,e),i=n.size*.8;t=t.map(o=>({...o,d:o.d*i,polish:.55}));let s=new Ce().makeRotationFromEuler(new Gt(e()*6.28,e()*6.28,e()*6.28));t=Un(t,s);let r=new M((e()-.5)*.24,(e()-.5)*.2,(e()-.5)*.24);return t=Un(t,new Ce().makeTranslation(r.x,r.y,r.z)),t}function im(n){let e=Nt(n),t=Gn(e),i=new M;t.forEach(o=>i.add(o)),i.multiplyScalar(1/Math.max(1,t.length));let s=0;for(let o of t)s=Math.max(s,o.length());let r=[];for(let o of e.faces){let a=new M;o.verts.forEach(c=>a.add(c)),a.multiplyScalar(1/o.verts.length);let l=n[o.pid].n;r.push({p:a,n:l});for(let c of o.verts)r.push({p:c.clone().lerp(a,.25),n:l})}return{poly:e,vs:t,c:i,ext:s,samples:r,vol:ei(e)}}function AM(n,e,t){let r=1.6649999999999998,o=new Rs(46,46,46,.074,new M(-r,-r,-r)),a=Math.min(r-.12,e.ext+.24+(n.lump-1)*1.05),l=n.seed%113,c=new M;return o.fill((h,d,u)=>{let f=Math.hypot(h,d,u)||1e-6;c.set(h/f,d/f,u/f);let p=a*(1+.17*vn(c.x*1.6,c.y*1.6,c.z*1.6,3,l)+.05*vn(c.x*5,c.y*5,c.z*5,2,l+3));p=Math.min(r-.1,Math.max(p,e.ext+.16)),d<-a*.62&&(p=Math.min(p,-a*.62/Math.min(-.2,c.y)+.02));let v=(p-f)*4,g=-ia(t,new M(h,d,u));g<.035&&(v=Math.min(v,(g-.035)*8));let m=p-f<.09?0:1;return{d:v,m:g<.16&&m===1?2:m}}),o}function RM(n){let e=Ou[n.matrix],t=Uc[n.matrix],i=Tt[n.species].rough,s=n.seed%71;return(r,o,a,l)=>{let c=.8+.35*_i(r*7,o*7,a*7,s)+.12*_i(r*23,o*23,a*23,s+1),h=l===0?e:t;if(l===2&&(h=[t[0]*.5+i[0]*.5,t[1]*.5+i[1]*.5,t[2]*.5+i[2]*.5]),l===0){let d=.72+.3*_i(r*3,o*3,a*3,s+9),u=Math.max(0,_i(r*2.2,o*2.2,a*2.2,s+4))*.9,f=c*d*.66;return[(h[0]*(1-u)+.42*u)*f,(h[1]*(1-u)+.26*u)*f,(h[2]*(1-u)+.15*u)*f]}return[h[0]*c,h[1]*c,h[2]*c]}}function aa(){let n=Cs(D.field,D.colorFn,{ao:.6,aoR:.3});D.rock.geometry.dispose(),D.rock.geometry=n,D.dirty=!1}function CM(){let n=0,e=new M;for(let t of D.info.samples)e.copy(t.p).addScaledVector(t.n,.1),D.field.sample(e.x,e.y,e.z)<=0&&n++;return n/D.info.samples.length}function la(){D.exp=CM(),D.expFill.style.width=Math.round(D.exp*100)+"%",D.expLab.textContent=Math.round(D.exp*100)+"%",D.exp>=.82&&!D.ready&&(D.ready=!0,D.takeBtn.disabled=!1,D.takeBtn.classList.add("pulse"),Zr("\u6676\u4F53\u9732\u51FA\u6765\u4E86 \xB7 \u53EF\u4EE5\u53D6\u51FA","good"),Me.sparkle())}function Zr(n,e=""){D.hint.className="hint "+e,D.hint.innerHTML=n}var Hu=new pn;function Vu(n){Hu.setFromCamera(new ce(n.nx,n.ny),D.camera);let e=Hu.intersectObject(D.rock,!1)[0],t=Hu.intersectObject(D.gem.mesh,!1)[0];if(t&&(!e||t.distance<e.distance))return{gem:!0,point:t.point};if(!e)return null;let i=new Ce().copy(D.spin.matrixWorld).invert(),s=e.point.clone().applyMatrix4(i),r=e.face.normal.clone();return{point:e.point,lp:s,ln:r}}function sm(n,e,t){return ia(D.planes,new M(n,e,t))>-.035}function PM(n){let e=n.lp.clone().addScaledVector(n.ln,-.1),t=.34;D.field.carve(e,t,1,D.n++%97,sm),aa(),Me.chisel(),wt(16),D.shake=.1;let i=n.point,s=n.ln.clone().transformDirection(D.spin.matrixWorld);D.debris.burst(i.clone().addScaledVector(s,.05),10,{speed:1.8,up:1.8,dir:s,color:new Ne(...Uc[D.rough.matrix]).multiplyScalar(.9),scale:.8}),D.dust.emit(i,10,{speed:.6,up:.2,life:1.6,dir:s});let r=ia(D.planes,e)+t*.75;if(r>.02){let o=Tt[D.rough.species].tough,a=Qn(r/.28,0,1)*(1.15-o),l=Math.random();if(!D.sess.crackInside&&l<a*.5){let c=new M().subVectors(e,D.info.c).normalize().cross(new M(Math.random(),Math.random(),Math.random()).normalize()).normalize(),h=D.info.c.clone().lerp(e,.55),d=.16+a*.3;D.gem.addCrack(c,h,d),D.sess.crackInside=!0,D.sess.crackSevere=a>.55,D.sess.crack={n:c.toArray(),c:h.toArray(),r:d},Me.crack(),wt(60),D.shake=.3,Lt(D.ctx.ui,D.sess.crackSevere?"\u4E00\u9524\u4E0B\u53BB\uFF0C\u6676\u4F53\u91CC\u70B8\u5F00\u4E00\u9053\u5927\u88C2\uFF01":"\u6676\u4F53\u91CC\u88C2\u4E86\u4E00\u9053\u7EB9",!0)}else{let c=new M().subVectors(e,D.info.c).normalize(),h=-1/0;for(let f of D.info.vs)h=Math.max(h,c.dot(f));let d=h-Math.min(.18,r*.6+.03),u=D.info.vol;D.planes=[...D.planes,{n:c,d,tier:"chip",polish:.2}],D.gem.setPlanes(D.planes),D.info=im(D.planes),D.sess.chipLoss=(D.sess.chipLoss||0)+(1-D.info.vol/u),Me.tink(),D.sparks.emit(i,18,{speed:3,up:.4,life:.5,dir:s,spread:1.3}),Lt(D.ctx.ui,"\u5D29\u4E86\u4E00\u89D2\uFF0C\u4E22\u4E86\u4E9B\u5206\u91CF",!0)}}la()}function IM(n){let e=n.lp.clone().addScaledVector(n.ln,-.05);D.field.carve(e,.16,.42,D.n++%97,sm),D.dirty=!0;let t=n.ln.clone().transformDirection(D.spin.matrixWorld);D.dust.emit(n.point,3,{speed:.8,up:.25,life:1.2,dir:t,spread:1.4}),Math.random()<.3&&D.sparks.emit(n.point,2,{speed:2.5,up:.3,life:.35,dir:t})}function tm(n){if(n===D.lightOn)return;D.lightOn=n;let e=D.rock.material;e.transparent=n,e.opacity=n?.26:1,e.depthWrite=!n,e.needsUpdate=!0;let t=Tt[D.rough.species].tint;D.gem.mat.uniforms.uGlow.value.set(n?t[0]*.5:0,n?t[1]*.5:0,n?t[2]*.5:0),D.lamp.intensity=n?9:0,n&&(D.lightUses--,ca(),Me.whoosh())}function ca(){for(let[n,e]of Object.entries(D.toolEls))e.classList.toggle("on",D.tool===n);D.toolEls.light.querySelector(".cnt").textContent=`\u4F59 ${D.lightUses}`,D.lightUses<=0&&(D.toolEls.light.style.opacity=.35)}async function nm(){if(D.taking)return;D.taking=!0,D.takeBtn.disabled=!0,D.takeBtn.classList.remove("pulse"),Me.crumble(),wt(40);let n=new M;for(let c=0;c<6;c++)n.set((Math.random()-.5)*1.4,(Math.random()-.5)*1.2,(Math.random()-.5)*1.4).applyMatrix4(D.spin.matrixWorld),D.debris.burst(n,8,{speed:2.2,up:2.4,color:new Ne(...Uc[D.rough.matrix]).multiplyScalar(.85),scale:1.1}),D.dust.emit(n,8,{speed:1,up:.3,life:2});let e=D.rock.material;e.transparent=!0,e.depthWrite=!1,e.needsUpdate=!0,await Dn(.6,c=>{e.opacity=1-c,D.rock.scale.setScalar(1+c*.08)},An.out),D.rock.visible=!1,Zr(""),D.turn.auto=.5,D.gem.setPolishAll(.7);let t=D.spin.position.clone(),i=D.camera.position.clone(),s=new M(0,1.3,6.4);await Dn(1.3,c=>{D.spin.position.y=t.y+c*.25,D.camera.position.lerpVectors(i,s,c),D.camera.lookAt(0,.2+c*.05,0)},An.inOut);let r=Tt[D.rough.species],o=D.sess;o.xtal=D.planes.map(c=>({n:c.n.toArray(),d:c.d,tier:c.tier})),o.xtalVol=D.info.vol;let a=D.info.vol*Math.pow(Ps,3)*.001*r.density/.2;o.roughCt=a,Me.reveal();let l=R("div",{class:"species-reveal"},R("div",{class:"nm"},r.name),R("div",{class:"ds"},`\u539F\u6676 ${a.toFixed(2)} ct \xB7 ${r.note}`),D.rough.rare?R("div",{class:"ds",style:{color:"var(--brass-2)"}},`\u5F02\u8C61 \xB7 ${Tc[D.rough.rare].name}\uFF1A${Tc[D.rough.rare].note}`):null);D.ctx.ui.append(l),requestAnimationFrame(()=>l.classList.add("on")),await dt(900),D.bottom.innerHTML="",D.bottom.append(R("button",{class:"btn primary grow pulse",onclick:()=>{Me.click(),D.ctx.goto("plan",{})}},"\u8BBE\u8BA1\u5207\u5DE5")),D.toolsEl.style.display="none"}var LM={bloom:!0,async enter(n,e){let t=e&&e.rough;t||(t=Ts((Date.now()/1e3|0)%1e5+7,{force:new URLSearchParams(location.search).get("s")||null})),n.session={rough:t,crackInside:!1,crackSevere:!1,chipLoss:0};let i=Pn(n,{cam:[0,2.3,10.4],look:[0,.1,0],floorY:-1.55,shadowR:1.9,keyI:62});D={ctx:n,rough:t,sess:n.session,B:i,scene:i.scene,camera:i.camera,n:1,tool:"hammer",lightUses:3,shake:0,exp:0},this.scene=i.scene,this.camera=i.camera,D.planes=TM(t),D.info=im(D.planes),D.field=AM(t,D.info,D.planes),D.colorFn=RM(t),D.spin=new Ze,D.spin.position.y=.15,i.scene.add(D.spin),D.rock=new me(new ut,ra({scale:7,bump:.3,rough:.88,sparkle:.5})),D.rock.castShadow=!0,D.rock.receiveShadow=!0,D.spin.add(D.rock),aa(),D.gem=new Rn(n.env,{species:t.species,sat:t.sat,clarity:t.clarity,seed:t.seed,planes:D.planes}),D.gem.setClarity(t.clarity,t.seed,D.info.ext),t.rare==="galaxy"&&D.gem.setGalaxy(t.seed,D.info.ext),D.spin.add(D.gem.group),D.turn=new xn(D.spin,{yaw:.6,pitch:.25}),D.lamp=new Yi(16773336,0,6,1.2),D.lamp.position.set(0,.2,-1.8),i.scene.add(D.lamp),D.debris=new ir(i.scene,{max:120,size:.05,floorY:-1.53}),D.dust=new kt(i.scene,{max:200,size:.45,color:11049092,opacity:.3,drag:1.6,gravity:-.03}),D.sparks=new kt(i.scene,{max:80,size:.1,color:16763274,additive:!0,opacity:1,drag:2.4,gravity:3}),qt(n,1);let s=t.lump>1.22?"\u5927\u5757":t.lump>1.1?"\u4E2D\u5757":"\u5C0F\u5757";n.ui.append(R("div",{class:"title",style:{top:"50px"}},R("div",{class:"k"},`\u6BDB\u6599 \xB7 ${s}`))),D.expFill=R("div",{class:"fill",style:{width:"0%"}}),D.expLab=R("span",{},"0%"),n.ui.append(R("div",{class:"meter",style:{top:"80px"}},R("div",{class:"lab"},R("span",{},"\u6676\u4F53\u9732\u51FA"),D.expLab),R("div",{class:"bar"},D.expFill))),D.hint=R("div",{class:"hint",style:{bottom:"196px"}}),n.ui.append(D.hint),D.toolEls={},D.toolsEl=R("div",{class:"tools",style:{bottom:"92px"}});for(let[o,a,l]of[["hammer","\u9524\u51FF","\u5FEB\xB7\u4F24\u6676"],["burr","\u6253\u78E8\u5934","\u6162\xB7\u5B89\u5168"],["light","\u900F\u5149",""]]){let c=R("div",{class:"tool",onclick:()=>{if(Me.click(),o==="light"){D.lightUses>0&&(D.tool="light",ca(),Zr("\u6309\u4F4F\u77F3\u5934 \xB7 \u900F\u5149\u770B\u6676\u4F53"));return}D.tool=o,ca(),Zr(o==="hammer"?"\u70B9\u77F3\u5934\u4E0B\u51FF \xB7 \u62D6\u52A8\u8F6C\u77F3\u5934":"\u5728\u77F3\u5934\u4E0A\u62D6\u52A8\u6253\u78E8 \xB7 \u4E0D\u4F24\u6676\u4F53")}},R("span",{html:wM[o]}),R("span",{},a),R("span",{class:"cnt"},l));D.toolEls[o]=c,D.toolsEl.append(c)}n.ui.append(D.toolsEl),D.takeBtn=R("button",{class:"btn primary grow",disabled:!0,onclick:()=>{Me.click(),nm()}},"\u53D6\u51FA\u6676\u4F53"),D.bottom=R("div",{class:"bottombar"},R("button",{class:"btn",onclick:()=>{Me.click(),n.goto("cabinet")}},"\u653E\u5F03"),D.takeBtn),n.ui.append(D.bottom),ca(),Zr("\u70B9\u77F3\u5934\u4E0B\u51FF \xB7 \u62D6\u52A8\u8F6C\u77F3\u5934<small>\u5916\u76AE\u53EA\u8BF4\u4E09\u5206\u8BDD\uFF1A\u5148\u7528\u900F\u5149\u770B\u770B\u6676\u4F53\u5728\u54EA</small>"),la();let r=new URLSearchParams(location.search);r.get("auto")&&this.autoplay(r.get("auto"))},async autoplay(n){await dt(600);let e=D.field,t=new M;for(let i=0;i<e.nz;i++)for(let s=0;s<e.ny;s++)for(let r=0;r<e.nx;r++){e.pos(r,s,i,t);let o=-ia(D.planes,t),a=n==="half"?t.z<-.1||t.y<-.3:!1;o>.03&&!a&&(e.d[e.idx(r,s,i)]=Math.min(e.d[e.idx(r,s,i)],-.5))}aa(),la(),n==="take"&&(await dt(300),nm())},down(n){D.down=n,D.last=n,D.moved=0,D.mode=null;let e=Vu(n);if(D.taking){D.mode="turn",D.turn.start();return}if(D.tool==="light"&&D.lightUses>0&&e){D.mode="light",tm(!0);return}if(D.tool==="burr"&&e&&!e.gem){D.mode="burr",Jt(.8,1.6);return}D.mode=e?"tap":"turn",D.mode==="turn"&&D.turn.start()},move(n){if(!D.down)return;let e=n.x-D.last.x,t=n.y-D.last.y;if(D.moved+=Math.hypot(e,t),D.last=n,D.mode==="tap"&&D.moved>10&&(D.mode="turn",D.turn.start()),D.mode==="turn")D.turn.move(e,t);else if(D.mode==="burr"){let i=performance.now();if(!D.lastBurr||i-D.lastBurr>45){D.lastBurr=i;let s=Vu(n);s&&!s.gem&&IM(s)}}},up(n){if(D.down){if(D.mode==="tap"){let e=Vu(n);e&&!e.gem?PM(e):e&&e.gem&&(Me.tink(),Lt(D.ctx.ui,"\u522B\u6572\u6676\u4F53"))}D.mode==="turn"&&D.turn.end(),D.mode==="burr"&&(Jt(0),D.dirty&&aa(),la()),D.mode==="light"&&(tm(!1),D.lightUses<=0&&(D.tool="hammer",ca(),Zr("\u70B9\u77F3\u5934\u4E0B\u51FF \xB7 \u62D6\u52A8\u8F6C\u77F3\u5934"))),D.down=null,D.mode=null}},update(n,e){D.turn.update(n),D.dirty&&(!D.lastMesh||e-D.lastMesh>.09)&&(D.lastMesh=e,aa(),Math.random()<.3&&la()),D.shake>0?(D.shake=Math.max(0,D.shake-n),D.spin.position.x=Math.sin(e*80)*D.shake*.12):D.spin.position.x=0,D.gem.update(D.camera),D.debris.update(n),D.dust.update(n),D.sparks.update(n)},resize(n,e){D&&D.B.resize(n,e)},exit(){Jt(0),D.gem.dispose(),D.scene.traverse(n=>{n.geometry&&n.geometry.dispose()})}},rm=LM;var O=null,Is=-.55,Di=.012,Ls=.06,kc=.6;function sr(n="sapphire",e="round"){let t=Ts(4242,{force:n});t.clarity=.08,t.sat=1;let i=Bn(t.seed*13+1),s=Xr(t.habit,i).map(d=>({...d,d:d.d*t.size*.8}));s=Un(s,new Ce().makeRotationFromEuler(new Gt(.4,.3,.2)));let r=ei(Nt(s)),o=Gn(Nt(s)),a=new M;o.forEach(d=>a.add(d)),a.multiplyScalar(1/o.length);let l=Ni(On[e].make()),c=Gn(Nt(l.planes)),h=1/0;for(let d of s){let u=d.d-d.n.dot(a);for(let f of c){let p=d.n.dot(f);p>1e-9&&(h=Math.min(h,u/p))}}return h*=.97,{rough:t,crackInside:!1,chipLoss:0,xtalVol:r,roughCt:2,xtal:s.map(d=>({n:d.n.toArray(),d:d.d,tier:d.tier})),cutId:e,fit:{R:new Ce().elements.slice(),c:a.toArray(),s:h,ct:1}}}function Kr(n,e=.01){let t=n.fit,i=new Ce().makeTranslation(...t.c).multiply(new Ce().fromArray(t.R)).multiply(new Ce().makeScale(t.s,t.s,t.s)),s=Un(n.xtal.map(h=>({n:new M(...h.n),d:h.d,tier:"xtal"})),i.clone().invert()),r=Ni(On[n.cutId].make()),o={};for(let h of r.tiers)o[h]=(Math.random()-.4)*e*2;let a=[...s,...r.planes.map(h=>({...h,d:h.d+o[h.tier]}))],l=ei(Nt(a)),c=t.s*Ps;return{planes:a.map(h=>({n:h.n.toArray(),d:h.d,tier:h.tier})),tierErr:o,vol:l,mmPerUnit:c,carat:l*c*c*c*.001*Tt[n.rough.species].density/.2}}function NM(n){return Vp[n]||n}function Xu(n){return n==="table"||n.startsWith("crown")||n==="star"}function Gu(n){let e=Math.max(Ls+.01,O.off0);return n>=Ls?.6*(1-(n-Ls)/(e-Ls)):Qn(.6+.4*(Ls-n)/.09,.6,1)}function zc(){let n=[...O.base],e=O.tiers[O.ti];if(e)for(let t of O.tierPlanes[e])n.push({...t,d:t.d+O.off,cur:!0});O.planes=n,O.gem.setPlanes(n,!1),O.gem.polish=n.map(t=>t.tier==="xtal"||t.tier==="chip"?.5:.24),O.gem.highlight=n.map(t=>t.cur?1:0),O.gem.uploadPlanes()}function hm(){let n=O.tiers[O.ti],e=Nt(O.base),t=Gn(e),i=0;for(let r of O.tierPlanes[n]){let o=-1/0;for(let a of t)o=Math.max(o,r.n.dot(a));i=Math.max(i,o-r.d)}O.off0=Math.max(.02,i+.004),O.off=O.off0,O.k=0,O.met=!1,O.overWarned=!1,zc();let s=O.tierPlanes[n].length;O.tierEl.innerHTML="",O.tierEl.append(R("span",{},`\u7B2C ${O.ti+1} / ${O.tiers.length} \u5C42`),R("b",{},`${NM(n)} \xD7 ${s}`)),O.nextBtn.disabled=!0,O.nextBtn.textContent=O.ti===O.tiers.length-1?"\u5B8C\u6210\u523B\u9762":"\u4E0B\u4E00\u5C42",jr("\u6309\u4F4F\u7814\u78E8 \xB7 \u63A8\u5230\u4EA4\u6C47\u70B9\u5C31\u677E\u624B"),um()}function um(){let n=Gu(O.off);O.gFill.style.width=n*100+"%",O.gMk.style.left=n*100+"%";let e=Gu(Di),t=Gu(-Di);O.gSweet.style.left=e*100+"%",O.gSweet.style.width=(t-e)*100+"%";let i=O.off*O.mmPerUnit;O.gLab.textContent=O.off>Di?`\u5DEE ${i.toFixed(2)} mm`:O.off<-Di?`\u8FC7 ${(-i).toFixed(2)} mm`:"\u4EA4\u6C47"}function jr(n,e=""){O.hint.className="hint "+e,O.hint.innerHTML=n}async function Wu(){if(O.busy)return;O.busy=!0;let n=O.tiers[O.ti];O.tierErr[n]=O.off;for(let i of O.tierPlanes[n])O.base.push({...i,d:i.d+O.off});let e=!Xu(n);if(O.ti++,O.ti>=O.tiers.length){await DM();return}let t=O.tiers[O.ti];e&&Xu(t)&&(O.caption.innerHTML="\u8F6C\u80F6<small>\u4EAD\u90E8\u5B8C\u6210 \xB7 \u7FFB\u8FC7\u6765\u78E8\u51A0\u90E8</small>",O.caption.classList.add("on"),Me.whoosh(),await dt(1100),O.caption.classList.remove("on")),hm(),O.busy=!1}async function DM(){O.grinding=!1,gn(0),zc();let n=O.sess,e=Nt(O.base),t=ei(e),i=Tt[n.rough.species];n.facet={planes:O.base.map(s=>({n:s.n.toArray(),d:s.d,tier:s.tier})),tierErr:O.tierErr,vol:t,mmPerUnit:O.mmPerUnit,carat:t*Math.pow(O.mmPerUnit,3)*.001*i.density/.2},jr("\u523B\u9762\u5B8C\u6210","good"),Me.meet(),await dt(500),O.ctx.goto("polish",{})}function om(n){let e=Math.atan2(n.z,n.x),t=new Pt().setFromAxisAngle(new M(0,1,0),e),i=n.clone().applyQuaternion(t),s=Math.atan2(i.y,i.x);return new Pt().setFromAxisAngle(new M(0,0,1),-Math.PI/2-s).multiply(t)}function am(){let n=O.tiers[Math.min(O.ti,O.tiers.length-1)],e=new M(0,Xu(n)?-1:1,0).applyQuaternion(O.gemPivot.quaternion),t=O.gemPivot.position.clone().addScaledVector(e,.75*kc),i=O.gemPivot.position.clone().addScaledVector(e,5.5);cm(O.dop,t,i),cm(O.dopCap,O.gemPivot.position.clone().addScaledVector(e,.45*kc),t.clone().addScaledVector(e,.05))}var Bc=new M,lm=new Pt,FM=new M(0,1,0);function cm(n,e,t){Bc.subVectors(t,e);let i=Bc.length();n.position.copy(e).addScaledVector(Bc,.5),lm.setFromUnitVectors(FM,Bc.normalize()),n.quaternion.copy(lm),n.scale.set(1,i,1)}var UM={bloom:!0,async enter(n){let e=new URLSearchParams(location.search);(!n.session||!n.session.fit)&&(n.session=sr(e.get("s")||"sapphire",e.get("c")||"round"));let t=n.session,i=Pn(n,{cam:[1.1,3.3,8.2],look:[0,-.15,0],floorY:Is-.9,shadowR:3.4,keyI:75,keyPos:[-2.5,7,3]});O={ctx:n,sess:t,B:i,scene:i.scene,camera:i.camera,tierErr:{},ti:0,off:0,k:0,grinding:!1,kT:0,spin:0},this.scene=i.scene,this.camera=i.camera;let s=t.fit,o=new Ce().makeTranslation(...s.c).multiply(new Ce().fromArray(s.R)).multiply(new Ce().makeScale(s.s,s.s,s.s)).clone().invert(),a=t.xtal.map(m=>({n:new M(...m.n),d:m.d,tier:m.tier==="chip"?"chip":"xtal"}));O.base=Un(a,o),O.mmPerUnit=s.s*Ps;let l=Ni(On[t.cutId].make());O.cut=l,O.tiers=l.tiers,O.tierPlanes={};for(let m of O.tiers)O.tierPlanes[m]=l.planes.filter(_=>_.tier===m);let c=t.rough;if(O.gemPivot=new Ze,O.gemPivot.scale.setScalar(kc),i.scene.add(O.gemPivot),O.gem=new Rn(n.env,{species:c.species,sat:c.sat,clarity:c.clarity,seed:c.seed,planes:O.base}),O.gem.setClarity(c.clarity,c.seed,1),c.rare==="galaxy"&&O.gem.setGalaxy(c.seed,1),t.crack){let m=new M(...t.crack.n).transformDirection(o),_=new M(...t.crack.c).applyMatrix4(o);O.gem.addCrack(m,_,t.crack.r/s.s),t.crackLocal={n:m.toArray(),c:_.toArray(),r:t.crack.r/s.s}}O.gem.mat.uniforms.uEdge.value=.42,O.gemPivot.add(O.gem.group);let h=Up("steel");O.lap=new me(new bt(2.7,2.7,.1,96),[new Ke({color:2763824,metalness:.9,roughness:.35,envMap:n.env.metal}),new Ke({map:h,metalness:.75,roughness:.32,envMap:n.env.metal,envMapIntensity:.9}),new Ke({color:2105894,metalness:.9,roughness:.4})]),O.lap.position.set(-1.45,Is-.05,-.55),O.lap.receiveShadow=!0,i.scene.add(O.lap);let d=new me(new Xs(2.65,96),new qi({color:724240,metalness:0,roughness:.04,transparent:!0,opacity:.22,envMap:n.env.metal,envMapIntensity:1.6,clearcoat:1}));d.rotation.x=-Math.PI/2,d.position.set(-1.45,Is+.004,-.55),i.scene.add(d);let u=new me(new bt(3.25,3.1,.55,96,1,!0),new Ke({color:1384475,roughness:.45,metalness:.3,side:wn}));u.position.set(-1.45,Is-.18,-.55),i.scene.add(u);let f=new me(new Ut(3.25,.05,10,120),new Ke({color:13215339,metalness:1,roughness:.3,envMap:n.env.metal}));f.rotation.x=Math.PI/2,f.position.set(-1.45,Is+.09,-.55),i.scene.add(f);let p=new Ke({color:13215339,metalness:1,roughness:.28,envMap:n.env.metal}),v=new Ke({color:10133672,metalness:1,roughness:.25,envMap:n.env.metal});O.dop=new me(new bt(.045,.045,1,16),p),O.dop.castShadow=!0,i.scene.add(O.dop),O.dopCap=new me(new bt(.11,.05,1,20),new Ke({color:3807760,roughness:.6})),i.scene.add(O.dopCap),O.slurry=new kt(i.scene,{max:260,size:.1,color:12567752,opacity:.55,drag:1.2,gravity:3.5}),O.mist=new kt(i.scene,{max:120,size:.6,color:11975874,opacity:.12,drag:2,gravity:-.2}),O.spark=new kt(i.scene,{max:40,size:.22,color:16773584,additive:!0,opacity:1,drag:1}),qt(n,3),O.tierEl=R("div",{class:"title",style:{top:"52px",display:"flex",flexDirection:"column",gap:"4px",fontSize:"12px",color:"var(--text-2)",letterSpacing:"0.3em"}}),n.ui.append(O.tierEl),O.tierEl.style.alignItems="center",O.gFill=R("div",{class:"fill"}),O.gSweet=R("div",{class:"sweet"}),O.gMk=R("div",{class:"mk"}),O.gLab=R("span",{}),n.ui.append(R("div",{class:"meter",style:{top:"104px",width:"260px",marginLeft:"-130px"}},R("div",{class:"lab"},R("span",{},"\u8DDD\u4EA4\u6C47\u70B9"),O.gLab),R("div",{class:"bar"},O.gFill,O.gSweet,O.gMk))),O.hint=R("div",{class:"hint",style:{bottom:"100px"}}),n.ui.append(O.hint),O.caption=R("div",{class:"caption"}),n.ui.append(O.caption),O.nextBtn=R("button",{class:"btn primary grow",disabled:!0,onclick:()=>{Me.click(),Wu()}},"\u4E0B\u4E00\u5C42"),n.ui.append(R("div",{class:"bottombar"},O.nextBtn));let g=O.tierEl;g.style.fontFamily="var(--serif)",hm(),O.gemPivot.quaternion.copy(om(O.tierPlanes[O.tiers[0]][0].n)),am(),e.get("auto")&&this.autoplay(+e.get("auto"))},async autoplay(n){await dt(500);for(let e=0;e<Math.min(n||99,O.tiers.length);e++)O.off=(Math.random()-.5)*.012,zc(),await Wu(),await dt(80);O.ti<O.tiers.length&&(this.down(),await dt(1500))},down(){O.busy||(O.grinding=!0,gn(1,1),wt(10))},up(){O.grinding&&(O.grinding=!1,gn(.25,0),Math.abs(O.off)<=Di&&!O.busy?(Lt(O.ctx.ui,"\u4EA4\u6C47 \xB7 \u521A\u521A\u597D"),setTimeout(()=>{O.grinding||Wu()},650)):O.off<-Di?jr("\u78E8\u8FC7\u4E86 \xB7 \u8FD9\u5C42\u53EA\u80FD\u8FD9\u6837\u4E86","warn"):O.off<Ls&&jr("\u5FEB\u5230\u4E86 \xB7 \u8F7B\u70B9\u6309","good"))},update(n,e){let t=O.tiers[Math.min(O.ti,O.tiers.length-1)],i=O.tierPlanes[t];if(O.spin+=n*(O.grinding?9:5),O.lap.rotation.y=O.spin,O.grinding&&O.ti<O.tiers.length&&!O.busy){let d=Qn(O.off*1.25,.028,.7),u=O.off;O.off-=d*n,zc(),um(),u>Di&&O.off<=Di&&(Me.meet(),wt(25),O.met=!0,O.spark.emit(O.gemPivot.position.clone().setY(Is+.05),12,{speed:1.5,up:1,life:.6}),jr("\u4EA4\u6C47\u4E86 \xB7 \u677E\u624B\uFF01","good")),u>=-Di&&O.off<-Di&&!O.overWarned&&(O.overWarned=!0,Me.over(),wt(40),jr("\u78E8\u8FC7\u4E86\uFF01","warn")),O.off<Ls&&(O.nextBtn.disabled=!1),gn(1,O.off<Ls?.4:1);let f=O.gemPivot.position.clone();f.y=Is+.03,O.slurry.emit(f,2,{speed:2.4,up:.8,life:.7,dir:new M(.3,.1,1),spread:.7}),Math.random()<.3&&O.mist.emit(f,1,{speed:.4,up:.3,life:1.6})}O.kT+=n;let s=O.grinding?.26:1.1;O.kT>s&&(O.kT=0,O.k=(O.k+1)%i.length,O.grinding&&Me.click());let r=i[O.k],o=om(r.n);O.gemPivot.quaternion.slerp(o,1-Math.exp(-n*(O.grinding?16:5)));let a=r.d+O.off,l=r.n.clone().applyQuaternion(O.gemPivot.quaternion),c=Math.max(.05,-l.y)*a*kc,h=O.grinding?0:.22;O.gemPivot.position.y+=(Is+c+h-O.gemPivot.position.y)*(1-Math.exp(-n*10)),O.gemPivot.position.x=0,O.gemPivot.position.z=0,O.grinding&&(O.gemPivot.position.x=Math.sin(e*40)*.004),am(),O.gem.update(O.camera),O.slurry.update(n),O.mist.update(n),O.spark.update(n)},resize(n,e){O&&O.B.resize(n,e)},exit(){gn(0),O.gem.dispose()}},dm=UM;var K=null,qu=.1;function ha(n){let e=Nt(n),t=[];for(let s of e.faces)if(n[s.pid].tier==="girdle")for(let r of s.verts)t.push(r.y);t.length||(t=Gn(e).map(r=>r.y));let i=t.reduce((s,r)=>s+r,0)/t.length;return Un(n,new Ce().makeTranslation(0,-i,0))}var OM={silver:"#dcdad4",gold:"#e8c26c",rose:"#e8a993",platinum:"#c9cbcc"};function mm(){K.jw&&(K.piece.remove(K.jw.group),K.jw.dispose());let n=K.opt;K.jw=Pc(K.ctx.env,{kind:n.kind,metal:n.metal,planes:K.planes,gemScaleMM:K.mm,prongs:n.prongs,engrave:K.ctx.store.state.shopName?K.ctx.store.state.shopName+"\u73E0\u5B9D":""}),K.jw.group.traverse(t=>{t.isMesh&&(t.castShadow=!0)}),K.piece.add(K.jw.group),K.gem.group.scale.setScalar(K.mm),K.jw.gemGroup.add(K.gem.group),K.jw.setProngs((K.phase==="set",0));let e=n.kind==="ring";K.piece.position.y=e?.25:-.1,K.B.floor.position.y=e?.25-(8.6+1.7)*qu:-1.6,K.B.floor.visible=e,K.B.shadow.visible=e,K.B.shadow.position.y=K.B.floor.position.y+.004,K.camTo=e?{p:[0,1.7,11.2],l:[0,-.45,0]}:{p:[0,.5,5.2],l:[0,-.35,0]},K.closed=0}function BM(){let n=R("div",{class:"sheet",style:{bottom:"78px",paddingBottom:"6px"}}),e=(t,i,s)=>{let r=R("div",{class:i.length===4?"grid4":"grid2",style:{marginBottom:"10px"}}),o={};for(let[a,l,c,h]of i){let d=R("div",{class:"card"+(K.opt[s]===a?" on":""),style:{padding:"7px 4px"},onclick:()=>{Me.click(),K.opt[s]=a,Object.entries(o).forEach(([u,f])=>f.classList.toggle("on",u===String(a))),mm(),gm()}},h?R("div",{class:"sw",style:{width:"22px",height:"22px",margin:"0 auto 4px",background:h}}):null,R("div",{class:"nm",style:{fontSize:"13px"}},l),c?R("div",{class:"ds"},c):null);o[String(a)]=d,r.append(d)}return[R("div",{class:"sec-h"},R("span",{class:"t"},t)),r]};return n.append(...e("\u6B3E\u5F0F",[["ring","\u6212\u6307","\u65E5\u5E38\u4F69\u6234"],["pendant","\u540A\u5760","\u66F4\u663E\u77F3\u5934"]],"kind"),...e("\u91D1\u5C5E",Object.entries(di).map(([t,i])=>[t,i.name.replace("18K ",""),i.price+" \u91D1",OM[t]]),"metal"),...e("\u9576\u722A",[[4,"\u56DB\u722A","\u9732\u77F3\u591A"],[6,"\u516D\u722A","\u66F4\u7262"]],"prongs")),n}function gm(){let n=di[K.opt.metal];K.cost.textContent=`\u91D1\u6599 ${n.price} \u91D1`}async function fm(){let n=di[K.opt.metal],e=K.ctx.store.state;if(e.money<n.price){Lt(K.ctx.ui,"\u91D1\u4E0D\u591F\uFF0C\u6362\u4E2A\u4FBF\u5B9C\u7684\u91D1\u5C5E",!0);return}e.money-=n.price,K.ctx.store.save(),K.money.setMoney(e.money),Me.coin(),K.phase="drop",K.sheet.remove(),K.bottom.innerHTML="",K.turn.auto=0;let t=K.gem.group,i=2.5/qu;t.position.y=i,await Dn(.7,s=>{t.position.y=i*(1-s)},An.in),Me.drop(),wt(20),K.phase="prong",Hc("\u70B9\u4E00\u4E0B \xB7 \u538B\u4E00\u6839\u722A"),K.bottom.append(R("div",{class:"hint",style:{position:"static"}},`${K.closed} / ${K.jw.prongs.length}`))}async function pm(){if(K.phase!=="prong"||K.pressing)return;let n=K.jw.prongs[K.closed];n&&(K.pressing=!0,Me.prong(),wt(18),await Dn(.22,e=>n.setT(e),An.outBack),n.setT(1),K.closed++,K.bottom.firstChild.textContent=`${K.closed} / ${K.jw.prongs.length}`,K.pressing=!1,K.closed>=K.jw.prongs.length&&kM())}async function kM(){K.phase="done",Me.sparkle();let n=K.ctx.store.state;K.sess.piece={kind:K.opt.kind,metal:K.opt.metal,prongs:K.opt.prongs},K.turn.auto=.5,K.opt.kind==="ring"&&n.shopName?Hc(`\u9576\u597D\u4E86 \xB7 \u6212\u5708\u5185\u523B\u300C${n.shopName}\u73E0\u5B9D\u300D`,"good"):Hc("\u9576\u597D\u4E86","good"),await dt(600),K.bottom.innerHTML="",K.bottom.append(R("button",{class:"btn primary grow pulse",onclick:()=>{Me.click(),K.ctx.goto("reveal",{})}},"\u9001\u53BB\u9274\u5B9A"))}function Hc(n,e=""){K.hint.className="hint "+e,K.hint.innerHTML=n}var zM={bloom:!0,async enter(n){let e=new URLSearchParams(location.search);(!n.session||!n.session.facet)&&(n.session=sr(e.get("s")||"sapphire",e.get("c")||"round"),n.session.facet=Kr(n.session),n.session.polish=.97);let t=n.session,i=Pn(n,{fov:32,cam:[0,1.7,11.2],look:[0,-.45,0],floorY:-.8,shadowR:1.2,keyI:65,floor:"leather"});K={ctx:n,sess:t,B:i,scene:i.scene,camera:i.camera,phase:"choose",opt:{kind:e.get("k")||"ring",metal:e.get("m")||"gold",prongs:4}},this.scene=i.scene,this.camera=i.camera,K.planes=ha(t.facet.planes.map(r=>({n:new M(...r.n),d:r.d,tier:r.tier}))),K.mm=t.facet.mmPerUnit;let s=t.rough;K.gem=new Rn(n.env,{species:s.species,sat:s.sat,clarity:s.clarity,seed:s.seed,planes:K.planes}),K.gem.setClarity(s.clarity,s.seed,1),s.rare==="galaxy"&&K.gem.setGalaxy(s.seed,1),t.crackLocal&&K.gem.addCrack(new M(...t.crackLocal.n),new M(...t.crackLocal.c),t.crackLocal.r),t.polishArr&&t.polishArr.length===K.planes.length?(K.gem.polish=t.polishArr.slice(),K.gem.uploadPlanes()):K.gem.setPolishAll(t.polish??1),K.piece=new Ze,K.piece.scale.setScalar(qu),i.scene.add(K.piece),K.turn=new xn(K.piece,{yaw:-.55,pitch:.12,auto:.25,minP:-.6,maxP:.9}),mm(),K.money=qt(n,5),n.ui.append(R("div",{class:"title",style:{top:"52px"}},R("div",{class:"k"},"\u8D77\u7248 \xB7 \u9576\u5D4C"))),K.hint=R("div",{class:"hint",style:{top:"84px"}}),n.ui.append(K.hint),K.sheet=BM(),n.ui.append(K.sheet),K.cost=R("span",{style:{fontSize:"12px",color:"var(--text-2)",letterSpacing:"0.1em",whiteSpace:"nowrap"}}),K.bottom=R("div",{class:"bottombar"},K.cost,R("button",{class:"btn primary grow",onclick:()=>{Me.click(),fm()}},"\u9576\u4E0A\u53BB")),n.ui.append(K.bottom),gm(),Hc("\u62D6\u52A8\u8F6C\u7740\u770B"),e.get("auto")&&(async()=>{await dt(300),await fm();for(let r=0;r<6;r++)await pm(),await dt(60)})()},down(n){K.down=n,K.last=n,K.moved=0,K.turn.start()},move(n){if(!K.down)return;let e=n.x-K.last.x,t=n.y-K.last.y;K.moved+=Math.hypot(e,t),K.last=n,K.turn.move(e,t)},up(){K.turn.end(),K.down&&K.moved<10&&pm(),K.down=null},update(n){if(K.turn.update(n),K.camTo){let e=1-Math.exp(-n*4);K.camera.position.lerp(new M(...K.camTo.p),e),K.camLook=(K.camLook||new M(...K.camTo.l)).lerp(new M(...K.camTo.l),e),K.camera.lookAt(K.camLook)}K.gem.update(K.camera)},resize(n,e){K&&K.B.resize(n,e)},exit(){K.gem.dispose(),K.jw&&K.jw.dispose()}},xm=zM;function Yu(n){let e=ns[n.rind].col.map(r=>Math.round(Math.pow(r,.8)*235)),t=`rgb(${e[0]},${e[1]},${e[2]})`,i=`rgb(${e[0]*.55|0},${e[1]*.55|0},${e[2]*.55|0})`,s=[];if(n.songhua)for(let r=0;r<7;r++){let o=20+(n.seed*37+r*53)%60,a=18+(n.seed*17+r*29)%62;s.push(`radial-gradient(circle at ${o}% ${a}%, rgba(60,120,50,0.95) 0 2px, transparent 3px)`)}return n.mang&&s.push(`linear-gradient(${n.seed*23%180}deg, transparent 38%, rgba(0,0,0,0.28) 44%, rgba(0,0,0,0.28) 52%, transparent 58%)`),s.push("radial-gradient(circle at 34% 30%, rgba(255,255,255,0.22), transparent 45%)"),s.push(`radial-gradient(circle at 70% 75%, ${i}, transparent 70%)`),s.push(t),s.join(",")}function HM(n){let e=n.store.state,t=e.trips||0;if(!e.market||e.market.day!==t){let i=(Date.now()/1e3|0)%1e5,s=[0,1,2].map(r=>ti(i+r*977+13));if(!s.some(r=>r.songhua||r.mang))for(let r=1;r<40;r++){let o=ti(i+5e3+r*131);if(o.songhua||o.mang){s[2]=o;break}}e.market={day:t,items:s},n.store.save()}return e.market.items}function vm(n){let e=n.store.state,t=HM(n),i=R("div",{class:"modal-mask"}),s=R("div",{class:"modal",style:{background:"rgba(16,18,16,0.97)",color:"var(--text)",border:"1px solid var(--line-2)"}},R("h3",{},"\u8D4C \u77F3"),R("p",{style:{color:"var(--text-2)"}},"\u795E\u4ED9\u96BE\u65AD\u5BF8\u7389\u3002\u677E\u82B1\u591A\u534A\u6709\u7EFF\uFF0C\u87D2\u5E26\u5E38\u4F34\u597D\u79CD\uFF0C\u4F46\u53EA\u662F\u591A\u534A\u3002")),r=R("div",{class:"grid3"});t.forEach((o,a)=>{let l=[ns[o.rind].name,o.songhua?"\u677E\u82B1":null,o.mang?"\u87D2\u5E26":null].filter(Boolean),c=o.lump>1.17?"\u5927":o.lump>1.08?"\u4E2D":"\u5C0F",h=R("div",{class:"card"+(o.sold?" sold":""),style:{padding:"10px 4px",opacity:o.sold?.35:1},onclick:()=>{if(!o.sold){if(e.money<o.ask){Lt(n.ui,"\u91D1\u4E0D\u591F",!0);return}e.money-=o.ask,o.sold=!0,n.store.save(),Me.coin(),wt(20),i.remove(),n.goto("jadecut",{rough:o})}}},R("div",{class:"sw",style:{width:"58px",height:"50px",borderRadius:"52% 46% 50% 44% / 50% 54% 46% 50%",background:Yu(o)}}),R("div",{class:"nm"},c+"\u5757"),R("div",{class:"ds"},l.join("\xB7")),R("div",{class:"pr"},o.sold?"\u5DF2\u4E70":mn(o.ask)+" \u91D1"));r.append(h)}),s.append(r),s.append(R("div",{class:"acts"},R("button",{class:"btn",style:{color:"var(--text)",borderColor:"var(--line-2)"},onclick:()=>{Me.click(),i.remove()}},"\u518D\u770B\u770B"))),i.append(s),n.ui.append(i)}var Mm=n=>n.kind==="jade"?Yu(n):em(n),Vc=26,le=null;function VM(n,e,t){return 1-Math.abs(vn(n,e,.5,3,t))*2}function $u(n,e){let t=.7*vn(n*.22,e*.22,.5,3,3);t+=.32*VM(n*.55,e*.55,5);let i=e*.62+.9*vn(n*.25,e*.25,1.5,2,7),s=i-Math.floor(i);return t+=.28*Math.pow(s,3)-.12,t+=.1*vn(n*1.4,e*1.4,2.5,3,9),t+=1.3*Math.pow(Qn((Math.abs(n)-1.7)/1.6,0,1),1.5),t+=1.1*Math.pow(Qn((e-3.4)/1.8,0,1),1.5),Math.min(t,1.9)}function GM(n){let r=new Rs(38,62,25,.2,new M(-3.7,-5.6,-2.8)),o=le.nodules;return r.fill((a,l,c)=>{let h=($u(a,l)-c)*2+.3*vn(a*.9,l*.9,c*.9,3,n);l<-4.7&&(h=Math.min(h,(-4.7-l)*2+($u(a,l)+1.2-c)));for(let f of o){let p=Math.hypot(a-f.pos.x,l-f.pos.y,c-f.pos.z);p<f.r*1.6&&(h=Math.min(h,(p-f.r*1.02)*3))}let d=0,u=vn(a*.28+3.1,l*.28,c*.28,3,n+5);return Math.abs(u)<.016?d=1:vn(a*.5,l*.5,c*.5,2,n+8)>.36?d=2:Math.sin(l*1.1+vn(a*.3,l*.3,c*.3,2,n)*3)>.9&&(d=3),{d:h,m:d}}),r}var _m=[[.25,.215,.19],[.52,.5,.46],[.36,.24,.16],[.12,.11,.11]];function WM(n,e,t,i){let s=_m[i]||_m[0],r=.82+.3*_i(n*2.1,e*2.1,t*2.1,4),o=e<-4.6?.55:1;return[s[0]*r*o,s[1]*r*o,s[2]*r*o]}function XM(n,e){let t=new qs(n.r,4),i=t.getAttribute("position"),s=[],r=n.rough.kind==="jade",o=r?ns[n.rough.rind].col:Bu(n.rough),a=new M;for(let p=0;p<i.count;p++){a.fromBufferAttribute(i,p);let v=r?1+.09*vn(a.x*1.6,a.y*1.6,a.z*1.6,2,n.rough.seed%97):1+.16*vn(a.x*2.2,a.y*2.2,a.z*2.2,3,n.rough.seed%97)+.05*_i(a.x*9,a.y*9,a.z*9,3);a.multiplyScalar(v),i.setXYZ(p,a.x,a.y,a.z);let g=.75+.4*_i(a.x*5,a.y*5,a.z*5,11);r?s.push(1,1,1):s.push(o[0]*g,o[1]*g,o[2]*g)}t.setAttribute("color",new ze(s,3)),r&&(t.scale(1,.82,.92),t.setAttribute("aux",new ze(new Float32Array(i.count),1))),t.computeVertexNormals();let l=new me(t,r?$r(n.rough):ra({scale:9,bump:.3,rough:.6,sparkle:1.6}));l.castShadow=!0,l.receiveShadow=!0;let c=new Ze;if(c.add(l),r){c.position.copy(n.pos);let p=new me(new qs(n.r*1.18,3),new En({color:11067568,transparent:!0,opacity:0,side:Wt,blending:Ci,depthWrite:!1}));return c.add(p),{grp:c,mesh:l,halo:p}}let h=Tt[n.rough.species],d=new qi({color:new Ne(...h.tint.map(p=>Math.pow(p,1.4))),roughness:.06,metalness:.1,clearcoat:1,clearcoatRoughness:.03,envMap:e.metal,envMapIntensity:2.4,emissive:new Ne(...h.tint).multiplyScalar(.04)}),u=3+n.rough.seed%3;for(let p=0;p<u;p++){let v=new me(new Co(n.r*(.1+.05*(p%2)),0),d),g=new M(Math.sin(p*2.4+n.rough.seed)*.8,Math.cos(p*1.7)*.6,.7+.3*Math.sin(p)).normalize();v.position.copy(g).multiplyScalar(n.r*.98),v.scale.set(1,1.9,1),v.lookAt(g.clone().multiplyScalar(5)),v.rotateX(Math.PI/2),c.add(v)}c.position.copy(n.pos),c.rotation.set(Math.random()*.6,Math.random()*Math.PI,0);let f=new me(new qs(n.r*1.18,3),new En({color:15124885,transparent:!0,opacity:0,side:Wt,blending:Ci,depthWrite:!1}));return c.add(f),{grp:c,mesh:l,halo:f}}function bm(n){let e=0,t=0;for(let i=0;i<26;i++){let s=i/26*Math.PI*2*2.618,r=Math.acos(1-(i+.5)/26),o=new M(Math.sin(r)*Math.cos(s),Math.sin(r)*Math.sin(s),Math.cos(r)),a=n.pos.clone().addScaledVector(o,n.r*1.25);t++,le.field.sample(a.x,a.y,a.z)<=0&&e++}return e/t}function Sm(){let n=Cs(le.field,WM,{ao:.85,aoR:.7});le.wall.geometry.dispose(),le.wall.geometry=n}function Em(){le.haulEl.innerHTML="";for(let n=0;n<4;n++){let e=le.haul[n];le.haulEl.append(R("div",{class:"slot"+(e?" full":""),style:e?{"--rc":Mm(e)}:{}}))}le.doneBtn.disabled=le.haul.length===0,le.doneBtn.classList.toggle("pulse",le.haul.length>0&&le.stamina<=6)}function wm(n){le.stamina=n,le.staminaFill.style.width=n/Vc*100+"%",le.staminaLab.textContent=`${n} / ${Vc}`}function ua(n,e=""){le.hint.className="hint "+e,le.hint.innerHTML=n}var Ju=new pn;function qM(n){Ju.setFromCamera(new ce(n.nx,n.ny),le.camera);let e=le.nodules.filter(s=>!s.taken),t=Ju.intersectObjects(e.map(s=>s.vis.mesh),!1),i=Ju.intersectObject(le.wall,!1)[0];return t.length&&(!i||t[0].distance<=i.distance+.05)?{nodule:e.find(r=>r.vis.mesh===t[0].object),point:t[0].point}:i?{wall:!0,point:i.point,normal:i.face?i.face.normal.clone():new M(0,0,1)}:null}async function YM(n){if(le.haul.length>=4){Lt(le.ctx.ui,"\u77FF\u7BD3\u6EE1\u4E86",!0);return}n.taken=!0,Me.pop(),wt(18),le.haul.push(n.rough);let e=n.vis.grp.position.clone(),t=new M(-1.2+le.haul.length*.6,-4.2,8.5);le.dust.emit(e,12,{speed:1.2,up:.2,life:1.5}),await Dn(.7,i=>{n.vis.grp.position.lerpVectors(e,t,i),n.vis.grp.position.y+=Math.sin(i*Math.PI)*1.2,n.vis.grp.scale.setScalar(1-i*.6),n.vis.grp.rotation.y+=.08},An.inOut),le.scene.remove(n.vis.grp),Em(),Lt(le.ctx.ui,`\u6536\u4E0B\u4E00\u5757\u539F\u77F3\uFF08${le.haul.length}/4\uFF09`)}function ym(n){if(le.stamina<=0){ua("\u9550\u4F7F\u4E0D\u52A8\u4E86\uFF0C\u6536\u5DE5\u5427","warn");return}wm(le.stamina-1);let e=n.point,t=n.normal.lengthSq()>0?n.normal:new M(0,0,1),i=e.clone().addScaledVector(t,-.22),s=le.field.carve(i,.62+Math.random()*.16,1,le.seed++%89);Sm(),le.lampTarget.copy(e),Me.pick(),wt(14),le.shake=.12,le.debris.burst(e.clone().addScaledVector(t,.15),6+Math.min(10,Math.round(s*.6)),{speed:2.6,up:2.5,dir:t,color:9076080}),le.dust.emit(e.clone().addScaledVector(t,.2),14,{speed:.9,up:.25,life:2.2,dir:t,spread:1.5});let r=null;for(let o of le.nodules)!o.taken&&e.distanceTo(o.pos)<o.r+.45&&(r=o);r&&(Me.tink(),le.sparks.emit(e,14,{speed:4,up:.5,life:.5,dir:t,spread:1.4}));for(let o of le.nodules)o.taken||(o.exp=bm(o),!o.found&&o.exp>=.34&&(o.found=!0,setTimeout(()=>{Me.sparkle(),Lt(le.ctx.ui,"\u53D1\u73B0\u77FF\u7624\uFF01\u70B9\u5B83\u53D6\u4E0B")},260)));le.stamina===0?ua(le.haul.length?"\u9550\u4F7F\u4E0D\u52A8\u4E86 \xB7 \u6536\u5DE5\u5F00\u77F3":"\u9550\u4F7F\u4E0D\u52A8\u4E86 \xB7 \u518D\u6316\u6316\u9732\u51FA\u7684\u77FF\u7624","warn"):le.stamina<=6?ua(`\u8FD8\u80FD\u6316 ${le.stamina} \u9550`,"warn"):ua("\u70B9\u5CA9\u58C1\u4E0B\u9550 \xB7 \u9732\u51FA\u7684\u77FF\u7624\u70B9\u4E00\u4E0B\u53D6\u4E0B")}function JM(){let n=le.ctx,e=n.store.state;e.trips=(e.trips||0)+1,e.haul=[...e.haul||[],...le.haul].slice(-8),n.store.save(),Zu(n)}function Zu(n,e="cabinet"){let t=n.store.state,i=R("div",{class:"modal-mask"}),s=R("div",{class:"modal",style:{background:"rgba(22,17,16,0.97)",color:"var(--text)",border:"1px solid var(--line-2)"}},R("h3",{},"\u6311\u4E00\u5757\u5F00\u77F3"),R("p",{style:{color:"var(--text-2)"}},"\u5916\u76AE\u53EA\u8BF4\u4E09\u5206\u8BDD\u3002\u5927\u7684\u4E0D\u4E00\u5B9A\u597D\uFF0C\u597D\u7684\u4E0D\u4E00\u5B9A\u5927\u3002")),r=R("div",{class:"grid4",style:{gridTemplateColumns:"repeat(4, 1fr)"}});t.haul.forEach((o,a)=>{let l=o.kind==="jade",c=l?o.lump>1.17?"\u5927":o.lump>1.08?"\u4E2D":"\u5C0F":o.lump>1.22?"\u5927":o.lump>1.1?"\u4E2D":"\u5C0F";r.append(R("div",{class:"card",onclick:()=>{Me.click(),t.haul.splice(a,1),n.store.save(),i.remove(),n.goto(l?"jadecut":"strip",{rough:o})}},R("div",{class:"sw",style:{background:Mm(o),borderRadius:l?"52% 46% 50% 44% / 50% 54% 46% 50%":"50%"}}),R("div",{class:"nm"},c+"\u5757"),R("div",{class:"ds"},l?"\u7FE1\u7FE0":"\u5B9D\u77F3")))}),s.append(r),s.append(R("div",{class:"acts"},R("button",{class:"btn",style:{color:"var(--text)",borderColor:"var(--line-2)"},onclick:()=>{i.remove(),n.goto(e)}},"\u5148\u653E\u7740"))),i.append(s),n.ui.append(i)}var $M={bloom:!0,async enter(n){let e=(Date.now()/1e3|0)^(Math.random()*1e9|0);le={ctx:n,seed:e%1e3,haul:[],stamina:Vc,shake:0,lampTarget:new M(0,0,0),lampNow:new M(0,.5,0),t:0,nodules:[]};let t=new un;t.background=new Ne(197122),t.fog=new vo(328707,10,22);let i=new St(50,n.w/n.h,.1,60);i.position.set(0,.2,11),i.lookAt(0,-.2,0),le.scene=t,le.camera=i,this.scene=t,this.camera=i;let s=[],r=5;for(let m=0;m<r;m++){let _;for(let T=0;T<40;T++){let y=m===0?(Math.random()-.5)*1.6:(Math.random()-.5)*3.6,A=m===0?-.5+Math.random()*1.5:-3.6+Math.random()*7.2,w=.48+Math.random()*.18,x=m===0?.05:.2+Math.random()*.8;if(_=new M(y,A,$u(y,A)-w-x),s.every(b=>b.pos.distanceTo(_)>b.r+w+.5)){s.push({pos:_,r:w});break}}}s.forEach((m,_)=>{let T=e*31+_*7919>>>0||1,y=_===1||_>1&&T%10<3?ti(T):Ts(T);le.nodules.push({pos:m.pos,r:m.r*(.92+y.lump*.1),rough:y,exp:0,found:!1,taken:!1})}),le.field=GM(le.seed);let o=ra({scale:3.2,bump:.6,rough:.78,wet:.75,sparkle:.35});le.wall=new me(new ut,o),le.wall.castShadow=!0,le.wall.receiveShadow=!0,t.add(le.wall),Sm();for(let m of le.nodules)m.vis=XM(m,n.env),t.add(m.vis.grp),m.exp=bm(m);let a=new Ke({map:Vr("#3a2617",[1,3]),roughness:.85}),l=new Jn(.5,11,.5);for(let m of[-1,1]){let _=new me(l,a);_.position.set(m*2.15,-.3,1.9),_.rotation.z=m*.035,_.castShadow=!0,_.receiveShadow=!0,t.add(_)}let c=new me(new Jn(5.2,.55,.6),a);c.position.set(0,4.25,1.9),c.rotation.z=.02,c.castShadow=!0,c.receiveShadow=!0,t.add(c),t.add(new ci(7168602,657158,.06));let h=new Yi(16754784,9,12,1.6);h.position.set(-1.3,3,2.2),t.add(h);let d=new me(new bt(.09,.09,.22,16),new En({color:new Ne(16751168).multiplyScalar(2.5)}));d.position.copy(h.position),t.add(d);let u=new Ke({color:3812380,metalness:.8,roughness:.4});for(let m of[-.18,.18]){let _=new me(new bt(.11,.12,.05,16),u);_.position.copy(h.position),_.position.y+=m*.7,t.add(_)}let f=new me(new bt(.015,.015,.55,6),u);f.position.set(-1.3,3.45,2.2),t.add(f);let p=new hi(16773598,48,30,.36,.9,1.3);p.position.set(2.6,3.6,9.2),p.castShadow=!0,p.shadow.mapSize.set(1024,1024),p.shadow.bias=-5e-4,p.shadow.normalBias=.05,p.shadow.camera.near=4,p.shadow.camera.far=20,t.add(p),t.add(p.target);let v=new Zn(6256016,.25);v.position.set(-3,-2,6),t.add(v),le.head=p,le.lantern=h,le.debris=new ir(t,{max:90,size:.09,floorY:-4.75,color:8023394}),le.dust=new kt(t,{max:220,size:.9,color:10325630,opacity:.35,drag:1.4,gravity:-.05}),le.sparks=new kt(t,{max:80,size:.18,color:16761466,additive:!0,opacity:1,drag:2.5,gravity:4}),le.motes=new kt(t,{max:40,size:.12,color:15255968,opacity:.3,drag:.2,additive:!0}),n.ui.append(R("div",{class:"vignette"})),qt(n,0);let g=R("div",{class:"title",style:{top:"52px"}},R("div",{class:"k"},`\u6DF1\u5CA9\u77FF\u6D1E \xB7 \u7B2C ${(n.store.state.trips||0)+1} \u8D9F`));n.ui.append(g),le.staminaFill=R("div",{class:"fill",style:{width:"100%"}}),le.staminaLab=R("span",{},""),n.ui.append(R("div",{class:"meter",style:{top:"82px"}},R("div",{class:"lab"},R("span",{},"\u4F53\u529B"),le.staminaLab),R("div",{class:"bar"},le.staminaFill))),le.hint=R("div",{class:"hint",style:{bottom:"150px"}}),n.ui.append(le.hint),le.haulEl=R("div",{class:"haul",style:{bottom:"92px"}}),n.ui.append(le.haulEl),le.doneBtn=R("button",{class:"btn primary grow",onclick:()=>{Me.click(),JM()}},"\u6536\u5DE5\u5F00\u77F3"),n.ui.append(R("div",{class:"bottombar"},R("button",{class:"btn",onclick:()=>{Me.click(),n.goto("cabinet")}},"\u56DE\u5E97"),le.doneBtn)),wm(Vc),Em(),ua("\u70B9\u5CA9\u58C1\u4E0B\u9550 \xB7 \u9732\u51FA\u7684\u77FF\u7624\u70B9\u4E00\u4E0B\u53D6\u4E0B"),Mu(1),new URLSearchParams(location.search).get("auto")&&this.autoplay()},async autoplay(){for(let n=0;n<8;n++){let t=le.nodules[0].pos.clone();t.z+=1.2,t.x+=(Math.random()-.5)*.6,t.y+=(Math.random()-.5)*.6;let i=t.clone().project(le.camera);this.down({x:0,y:0,nx:i.x,ny:i.y}),this.up({x:0,y:0,nx:i.x,ny:i.y}),await dt(250)}},down(n){le.downP=n,le.downT=performance.now()},move(){},up(n){if(!le.downP)return;let e=Math.hypot((n.nx-le.downP.nx)*le.ctx.w,(n.ny-le.downP.ny)*le.ctx.h)/2;if(le.downP=null,e>18)return;let t=qM(n);if(t){if(t.nodule){t.nodule.exp>=.34?YM(t.nodule):ym({point:t.point,normal:new M(0,0,1)});return}ym(t)}},update(n,e){if(le.t+=n,le.lampNow.lerp(le.lampTarget,1-Math.exp(-n*4)),le.head.target.position.copy(le.lampNow),le.lantern.intensity=9+Math.sin(e*13)*.5+Math.sin(e*7.3)*.7+(Math.random()-.5)*.7,le.shake>0){le.shake=Math.max(0,le.shake-n);let t=le.shake*.5;le.camera.position.set(Math.sin(e*90)*t*.3,.2+Math.cos(e*77)*t*.3,11)}else le.camera.position.set(Math.sin(e*.3)*.05,.2+Math.sin(e*.21)*.04,11);le.camera.lookAt(0,-.2,0);for(let t of le.nodules){if(t.taken)continue;let i=t.found?.16+.1*Math.sin(e*3+t.pos.x):0;t.vis.halo.material.opacity+=(i-t.vis.halo.material.opacity)*Math.min(1,n*4)}Math.random()<n*2.5&&le.motes.emit(new M((Math.random()-.5)*5,(Math.random()-.5)*7,1+Math.random()*6),1,{speed:.06,up:.02,life:6}),Math.random()<n*.25&&Me.drip(),le.debris.update(n),le.dust.update(n),le.sparks.update(n),le.motes.update(n)},resize(n,e){le&&(le.camera.aspect=n/e,le.camera.updateProjectionMatrix())},exit(){le.scene.traverse(n=>{n.geometry&&n.geometry.dispose()})}},Tm=$M;function Gc(n){let s=new Rs(48,48,48,.058,new M(-1.363,-1.363,-1.363)),r=Math.min(1.363-.2,.9+(n.lump-1)*.8),o=n.seed%97,a=(l,c,h)=>{let d=l/1,u=c/.8,f=h/.92,p=Math.hypot(d,u,f)||1e-6;return r*(1+.15*vn(l*.8,c*.8,h*.8,3,o)+.035*vn(l*3.2,c*3.2,h*3.2,2,o+4))-p};return s.fill((l,c,h)=>({d:a(l,c,h)*4,m:1})),s.R0=r,s.depth=a,s}function Qr(n){return Cs(n,()=>[1,1,1],{ao:.55,aoR:.25,aux:(e,t,i,s)=>Math.max(0,Math.min(1,(n.depth(t,i,s)-.025)/.05))})}var Ku=50,ju={};function ZM(n){if(ju[n])return ju[n];let e=[];if(n==="bangle")for(let t=0;t<40;t++){let i=t/40*Math.PI*2;for(let[s,r]of[[0,0],[.1,0],[-.1,0],[0,.1],[0,-.1]])e.push(new M(Math.cos(i)*(1+s),r,Math.sin(i)*(1+s)))}else if(n==="buckle")for(let t=0;t<28;t++){let i=t/28*Math.PI*2;for(let s of[.38,.62,.9])for(let r of[-.08,.08])e.push(new M(Math.cos(i)*s,r,Math.sin(i)*s))}else for(let t=-4;t<=4;t++)for(let i=-4;i<=4;i++)for(let s of[.05,.22,.38]){let r=t/4.4,o=i/4.4*.75;r*r+(s/.5)**2+(o/.75)**2<.95&&e.push(new M(r,s,o))}return ju[n]=e,e}function Am(n){let e=[],t=(i,s=1)=>{let r=[];for(let o=0;o<=96;o++){let a=o/96*Math.PI*2;r.push([Math.cos(a)*i,Math.sin(a)*i*s])}return r};return n==="bangle"?e.push(t(1.17),t(.83)):n==="buckle"?e.push(t(1),t(.32)):e.push(t(1,.75)),e}var jM={bangle:.18,buckle:.16,cabochon:0};function yi(n,e,t,i=0){let s=Cn[n].mm,r=s/Ku,o=Math.abs(e.x)>.8?new M(0,1,0):new M(1,0,0),a=o.sub(e.clone().multiplyScalar(o.dot(e))).normalize(),l=new M().crossVectors(a,e);if(i){let d=Math.cos(i),u=Math.sin(i),f=a.clone().multiplyScalar(d).addScaledVector(l,u);l=l.clone().multiplyScalar(d).addScaledVector(a,-u),a=f}let c=t.clone().addScaledVector(e,(jM[n]+.03)*r),h=new Ce().makeBasis(a,e,l);return new Ce().makeTranslation(c.x,c.y,c.z).multiply(h).multiply(new Ce().makeScale(r,r,r))}function rr(n,e,t,i){let s=ZM(t),r=[],o=0,a=n.crack,l=0,c=0,h=new M;for(let g of s)if(h.copy(g).applyMatrix4(i),e.sample(h.x,h.y,h.z)>.04&&o++,r.push([h.x,h.y,h.z]),a){let m=a.n[0]*a.d,_=a.n[1]*a.d,T=a.n[2]*a.d;Math.hypot(h.x-m,h.y-_,h.z-T)<a.r&&(a.n[0]*h.x+a.n[1]*h.y+a.n[2]*h.z-a.d>0?l++:c++)}let d=Es(n,r),u=Math.min(1,d.green*.55+d.gmax*.45),f=l>0&&c>0,p=o/s.length,v=Jr({zhong:n.zhong,hue:n.hue,green:u,cotton:d.cotton,cracked:f,polish:1,shape:1,product:t});return{fit:p,green:u,cotton:d.cotton,cracked:f,value:p>.985?v.value:0,words:v.words}}function Qu(n){let e=Math.abs(n.x)>.8?new M(0,1,0):new M(1,0,0),t=e.sub(n.clone().multiplyScalar(e.dot(n))).normalize();return{u:t,v:new M().crossVectors(t,n)}}function KM(n,e,t,i){let{n:s,d:r}=t,{u:o,v:a}=Qu(s),l=s.clone().multiplyScalar(r),c={value:-1},h=e.R0;for(let d=-6;d<=6;d++)for(let u=-6;u<=6;u++){let f=l.clone().addScaledVector(o,d/6*h*.8).addScaledVector(a,u/6*h*.8),p=yi(i,s,f),v=rr(n,e,i,p),g=v.value+v.fit*10;g>c.value&&(c={value:g,f,e:v})}return c}function Wc(n,e,t){let i={};for(let s of Object.keys(Cn))i[s]=KM(n,e,t,s);return i}var de=null,QM={bangle:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><ellipse cx="22" cy="22" rx="17" ry="15"/><ellipse cx="22" cy="22" rx="12" ry="10.5"/><path d="M8 18c4-6 24-6 28 0" opacity=".5"/></svg>',buckle:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><circle cx="22" cy="22" r="16"/><circle cx="22" cy="22" r="5.5"/><path d="M22 6v-3M20 3h4" /><path d="M11 13c3-3 7-4 11-4" opacity=".5"/></svg>',cabochon:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><ellipse cx="22" cy="22" rx="15" ry="11.5"/><ellipse cx="18" cy="18" rx="5" ry="3" opacity=".55"/></svg>'};function ed(){de.ghost&&(de.inner.remove(de.ghost),de.ghost.traverse(h=>h.geometry&&h.geometry.dispose()));let n=de.kind,e=yi(n,de.cut.n,de.f),t=rr(de.rough,de.fieldB,n,e);de.cur={M:e,e:t};let i=t.fit>.985,s=i?t.cracked?16747098:15781774:16730682,r=new Ze,o=Cn[n].mm/Ku,{u:a,v:l}=Qu(de.cut.n),c=de.f.clone().addScaledVector(de.cut.n,-.006);for(let h of Am(n))for(let d of[0,.004,-.004]){let u=h.map(([p,v])=>c.clone().addScaledVector(a,p*o+d).addScaledVector(l,v*o+d)),f=new ut().setFromPoints(u);r.add(new Ar(f,new ds({color:s,transparent:!0,opacity:.95,depthTest:!1})))}r.renderOrder=10,r.traverse(h=>{h.renderOrder=10}),de.ghost=r,de.inner.add(r),de.stat.innerHTML="",de.stat.append(R("div",{class:"st"},R("div",{class:"v",style:{fontSize:"17px"}},t.words.color),R("div",{class:"l"},"\u8272")),R("div",{class:"st"},R("div",{class:"v",style:{fontSize:"17px"}},t.cracked?"\u6709\u88C2":t.words.clean),R("div",{class:"l"},"\u51C0")),R("div",{class:"st"},R("div",{class:"v",style:{fontSize:"17px",color:i?"":"#ff7a6a"}},i?"\u653E\u5F97\u4E0B":"\u51FA\u754C\u4E86"),R("div",{class:"l"},"\u6599")),R("div",{class:"st"},R("div",{class:"v",style:{fontSize:"17px",color:"var(--brass-2)"}},i?mn(t.value):"\u2014"),R("div",{class:"l"},"\u4F30\u4EF7"))),de.goBtn.disabled=!i,de.goBtn.style.opacity=i?1:.4}function Rm(n){de.kind=n;for(let[e,t]of Object.entries(de.cards))t.classList.toggle("on",e===n);de.f=de.best[n].f.clone(),ed(),de.note.textContent=`${Cn[n].name} \xB7 ${Cn[n].note}`}function da(n){let e=new URLSearchParams(location.search),t={};e.get("jz")&&(t.zhong=+e.get("jz")),e.get("jc")&&(t.colorAmt=+e.get("jc")),e.get("jh")&&(t.hue=e.get("jh")),e.get("jn")&&(t.cotton=+e.get("jn"));let i=ti(n,t);e.get("nocrack")&&(i.crack=null);let s=Gc(i),r={n:new M(.15,.05,1).normalize(),d:.05},o=s.clone();return o.clipPlane(r.n,r.d,!1),o.depth=s.depth,o.R0=s.R0,{jade:i,cut:{n:r.n.toArray(),d:r.d},fieldB:o,field:s}}var e1={bloom:!0,async enter(n){let e=new URLSearchParams(location.search),t=n.session;(!t||!t.jade||!t.fieldB)&&(t=n.session=da(+(e.get("seed")||21)));let i=t.jade,s=Pn(n,{cam:[0,1.1,7.4],look:[0,.02,0],floorY:-1.25,shadowR:1.6,keyI:60});this.scene=s.scene,this.camera=s.camera;let r={n:new M(...t.cut.n),d:t.cut.d};de={ctx:n,sess:t,rough:i,B:s,cut:r,scene:s.scene,camera:s.camera,fieldB:t.fieldB,field:t.fieldB},de.mat=$r(i),de.spin=new Ze,de.spin.position.y=.05,de.spin.rotation.x=.12,de.inner=new Ze,de.spin.add(de.inner),s.scene.add(de.spin);let o=Cs(de.fieldB,()=>[1,1,1],{ao:.55,aoR:.25,aux:(d,u,f,p)=>Math.max(0,Math.min(1,(de.fieldB.depth(u,f,p)-.025)/.05))});de.mesh=new me(o,de.mat),de.mesh.castShadow=!0,de.mesh.receiveShadow=!0,de.inner.add(de.mesh),de.spin.updateMatrixWorld();let a=s.camera.position.clone().sub(de.spin.position).normalize().applyQuaternion(de.spin.quaternion.clone().invert());de.inner.quaternion.setFromUnitVectors(r.n.clone().negate(),a.add(new M(.1,.06,0)).normalize()),de.spin.updateMatrixWorld(!0),de.best=t.best||Wc(i,de.fieldB,r),qt(n,2,es),n.ui.append(R("div",{class:"title",style:{top:"50px"}},R("div",{class:"k"},"\u53D6 \u6599"),R("div",{class:"sub",style:{marginTop:"6px"}},"\u62D6\u52A8\u91D1\u7EBF \xB7 \u628A\u989C\u8272\u5708\u8FDB\u53BB\uFF0C\u907F\u5F00\u88C2\u548C\u68C9")));let l=R("div",{class:"sheet",style:{paddingBottom:"0",bottom:"84px"}});de.stat=R("div",{class:"stat-row"}),de.note=R("div",{class:"hint",style:{position:"static",fontSize:"12.5px",color:"var(--text-2)",marginBottom:"10px",letterSpacing:"0.12em"}});let c=R("div",{class:"grid3"});de.cards={};let h=null;for(let d of Object.keys(Cn)){let u=de.best[d],f=u.e.fit>.985;f&&(!h||u.e.value>de.best[h].e.value)&&(h=d);let p=R("div",{class:"card",onclick:()=>{Me.click(),Rm(d)}},R("div",{class:"ic",html:QM[d]}),R("div",{class:"nm"},Cn[d].name),R("div",{class:"pr",style:f?{}:{color:"#9b8f84"}},f?"\u2248 "+mn(u.e.value):"\u6599\u4E0D\u591F"));de.cards[d]=p,c.append(p)}l.append(de.stat,de.note,c),n.ui.append(l),de.goBtn=R("button",{class:"btn primary grow",onclick:()=>this.go()},"\u5F00\u59CB\u6210\u578B"),n.ui.append(R("div",{class:"bottombar"},de.goBtn)),Rm(h||"cabochon"),h&&de.cards[h].append(R("span",{class:"tag"},"\u6700\u503C")),e.get("auto")==="go"&&(await dt(600),this.go())},go(){if(!de.cur||de.cur.e.fit<=.985){Lt(de.ctx.ui,"\u91D1\u7EBF\u51FA\u754C\u4E86",!0);return}Me.click(),de.sess.pick={kind:de.kind,M:de.cur.M.elements.slice(),e:de.cur.e},de.ctx.goto("jadeshape",{})},down(n){de.down=n,this.move(n,!0)},move(n,e){if(!de.down)return;let t=new pn;t.setFromCamera(new ce(n.nx,n.ny),de.camera);let i=de.inner.getWorldQuaternion(new Pt),s=de.cut.n.clone().applyQuaternion(i),r=de.inner.localToWorld(de.cut.n.clone().multiplyScalar(de.cut.d)),o=new fn().setFromNormalAndCoplanarPoint(s,r),a=new M;if(!t.ray.intersectPlane(o,a))return;let l=de.inner.worldToLocal(a);if(e){de.grab=l.clone().sub(de.f);return}de.f.copy(l.sub(de.grab));let c=performance.now();(!de.lastG||c-de.lastG>50)&&(de.lastG=c,ed())},up(){de.down&&ed(),de.down=null},update(n,e){de.ghost&&de.ghost.traverse(t=>{t.material&&(t.material.opacity=.75+.2*Math.sin(e*3))})},resize(n,e){de&&de.B.resize(n,e)},exit(){de.scene.traverse(n=>{n.geometry&&n.geometry.dispose()})}},Cm=e1;var $e=null,t1=[-.86,0,.86],Im=[1.12,.12,-.88];function Pm(n,e,t,i,s,r,o){let a=Ni(On[e].make()),l=ha(a.planes),c=ei(Nt(l)),h=Ru(c*Math.pow(s/3.25,3),Tt[n].density),d={};a.tiers.forEach(p=>{d[p]=.002});let u={species:n,sat:o,clarity:.05,seed:77+r,tierErr:d,polish:1,carat:h,metal:i,kind:t},f=Ac(u);return{id:"m"+r,slot:r,master:!0,date:"\u65E7\u85CF",look:{species:n,sat:o,clarity:.05,seed:77+r,rare:null,crack:null},planes:na(l),polish:l.map(()=>1),mm:s,kind:t,metal:i,prongs:4,engrave:"",grade:f.grade,unique:!1,value:f.value,carat:+h.toFixed(2),words:f.words,text:"\u5E08\u7236\u7559\u4E0B\u7684\u3002"+f.text,name:Rc({species:n,kind:t,metal:i})}}function n1(n){let e=ti(4317,{zhong:.74,hue:"green",colorAmt:.78,cotton:.08});e.crack=null;let t="buckle",i=M,s=yi(t,new i(0,0,1),new i(.05,-.05,0)),r=[];for(let c=0;c<60;c++){let h=c/60*Math.PI*2,d=.4+c%3*.25;r.push(new i(Math.cos(h)*d,c%2*.1-.05,Math.sin(h)*d).applyMatrix4(s).toArray())}let o=Es(e,r),a=Math.min(1,o.green*.55+o.gmax*.45),l=Jr({zhong:e.zhong,hue:e.hue,green:a,cotton:o.cotton,cracked:!1,polish:1,shape:1,product:t});return{id:"mj"+n,slot:n,master:!0,date:"\u65E7\u85CF",jade:{zhong:e.zhong,hue:e.hue,J:e.J,crack:null,seed:e.seed,rind:e.rind},M:s.elements.slice(),kind:t,metal:null,polish:1,engrave:"",grade:l.grade,unique:l.unique,value:l.value,carat:0,words:l.words,text:"\u5E08\u7236\u7559\u4E0B\u7684\u3002"+l.text,name:Dc({zhong:e.zhong,hue:e.hue,green:a,product:t})}}function i1(n){n.seeded||(n.seeded=!0,n.pieces.push(Pm("sapphire","oval","ring","gold",2.6,0,1.08)),n.pieces.push(Pm("amethyst","emerald","pendant","silver",3.2,1,1.05)),n.pieces.push(n1(2)))}function td(n){return new M(t1[n%3],Im[Math.floor(n/3)],0)}function s1(n,e){let t=new Ke({map:Gr("#1d0a0f",[3,3]),roughness:.96}),i=new me(new Ri(4.2,5.2),t);i.position.set(0,.1,-.6),i.receiveShadow=!0,n.add(i);let s=new Ke({map:Vr("#2a170d",[1,2]),roughness:.55,metalness:.05}),r=new Ke({color:13215339,metalness:1,roughness:.32,envMap:e.metal,envMapIntensity:.8});for(let a of[1.62,.62,-.38,-1.38]){let l=new me(new Jn(2.9,.07,.9),s);l.position.set(0,a,-.15),l.receiveShadow=!0,l.castShadow=!0,n.add(l);let c=new me(new Jn(2.9,.018,.02),r);c.position.set(0,a+.03,.3),n.add(c)}for(let a of[-1.45,-.43,.43,1.45]){let l=new me(new Jn(a===-1.45||a===1.45?.12:.03,3.05,.9),s);l.position.set(a,.12,-.15),l.castShadow=!0,n.add(l)}let o=new Ke({map:Gr("#3a1019",[1,1]),roughness:.92});for(let a=0;a<9;a++){let l=td(a),c=new me(new bt(.26,.29,.08,40),o);c.position.set(l.x,l.y-.46,0),c.receiveShadow=!0,n.add(c)}}function r1(n){let e=n.data,t=Fn[e.grade],i=Fc(e);$e.focus=n,Me.click();let s=R("div",{class:"modal-mask",style:{background:"rgba(6,4,5,0.25)",alignItems:"end",display:"flex"}}),r=()=>{s.remove(),$e.focus=null};s.addEventListener("click",a=>{a.target===s&&r()});let o=R("div",{class:"cert paper show",style:{position:"relative",left:"auto",right:"auto",bottom:"auto",margin:"0 14px 14px",width:"100%"}},R("div",{class:"row1"},R("div",{class:"mini-seal"+(t.low?" low":"")},e.unique?"\u5B64":t.seal),R("div",{},R("div",{class:"nm"},e.name,e.unique?R("span",{class:"uniq-tag"},"\u5B64\u54C1"):null),R("div",{class:"meta"},`${i.meta} \xB7 ${e.jade?"":e.metal?di[e.metal].name+" \xB7 ":"\u88F8\u77F3 \xB7 "}${e.master?"\u5E08\u7236\u65E7\u85CF":e.date}`))),R("div",{class:"tx"},e.text),R("div",{class:"facts"},i.facts.map(([a,l])=>R("div",{},a,R("b",{},l)))),R("div",{class:"price"},R("span",{},"\u4F30\u4EF7"),R("b",{},mn(e.value)+" \u91D1")),R("div",{class:"acts"},e.master?null:R("button",{class:"btn",onclick:()=>{o1(n),r()}},"\u51FA\u552E"),R("button",{class:"btn primary",onclick:r},"\u653E\u56DE")));s.append(o),$e.ctx.ui.append(s)}function o1(n){let e=$e.ctx.store.state;e.money+=n.data.value,e.pieces=e.pieces.filter(t=>t.id!==n.data.id),$e.ctx.store.save(),Me.coin(),Lt($e.ctx.ui,`\u5356\u4E86 ${mn(n.data.value)} \u91D1`),$e.ctx.goto("cabinet",{},{fade:!1})}function a1(){let n=$e.ctx;if($e.menuEl){$e.menuEl.remove(),$e.menuEl=null;return}Me.click();let e=n.store.state;$e.menuEl=R("div",{class:"menu"},R("div",{onclick:()=>{$e.menuEl.remove(),$e.menuEl=null,nd(!0)}},"\u6539\u5E97\u53F7"),R("div",{onclick:t=>{vu(!ta()),t.target.textContent=ta()?"\u58F0\u97F3\uFF1A\u5F00":"\u58F0\u97F3\uFF1A\u5173"}},ta()?"\u58F0\u97F3\uFF1A\u5F00":"\u58F0\u97F3\uFF1A\u5173"),R("div",{onclick:()=>{$e.menuEl.remove(),$e.menuEl=null,xu(n.ui,{title:"\u91CD\u65B0\u5F00\u59CB",text:"\u67DC\u5B50\u91CC\u7684\u4E1C\u897F\u548C\u91D1\u90FD\u4F1A\u6E05\u7A7A\u3002",ok:"\u6E05\u7A7A",cancel:"\u7B97\u4E86",onOk:()=>{n.store.reset(),n.goto("cabinet")}})}},"\u91CD\u65B0\u5F00\u59CB")),n.ui.append($e.menuEl)}function nd(n=!1){let e=$e.ctx;xu(e.ui,{title:n?"\u6539\u5E97\u53F7":"\u7ED9\u94FA\u5B50\u8D77\u4E2A\u53F7",text:"\u4E24\u4E2A\u5B57\u6700\u597D\u3002\u4F1A\u523B\u5728\u4F60\u505A\u7684\u6BCF\u4E00\u679A\u6212\u6307\u5185\u5708\u3002",input:{value:e.store.state.shopName||"",max:4,placeholder:"\u5982\uFF1A\u62FE\u5149"},ok:"\u6302\u533E",onOk:t=>{t=(t||"").trim().slice(0,4)||"\u62FE\u5149",e.store.state.shopName=t,e.store.save(),$e.nameEl.textContent=t+"\u73E0\u5B9D",Me.stamp()}})}var l1={bloom:!0,async enter(n,e={}){let t=n.store.state;i1(t),n.store.save();let i=new un;i.background=Qi([[0,"#090607"],[1,"#030202"]],4,256);let s=new St(30,n.w/n.h,.1,50);s.position.set(0,.25,9.6),s.lookAt(0,.12,0),$e={ctx:n,scene:i,camera:s,items:[],focus:null},this.scene=i,this.camera=s,s1(i,n.env),i.add(new ci(10127992,1051144,.35));for(let a of Im){let l=new hi(16771272,7,4,.95,.8,1.6);l.position.set(0,a+.42,.55),l.target.position.set(0,a-.5,0),i.add(l,l.target)}let r=new Zn(16773340,.8);r.position.set(-2,4,6),i.add(r);for(let a of t.pieces){if(a.slot==null||a.slot>8)continue;let l=oa(n,a);l.jw&&l.jw.group.traverse(d=>{d.isInstancedMesh&&(d.visible=!1)});let c=new Ze,h=td(a.slot);c.position.copy(h),c.scale.setScalar(Uu(a)),c.position.y+=Kp(a),c.add(l.group),i.add(c),$e.items.push({data:a,pc:l,holder:c,base:c.position.clone(),phase:a.slot*.7})}t.shopName||(t.shopName=""),$e.nameEl=R("div",{class:"h",onclick:()=>nd(!0)},(t.shopName||"\u65E0\u540D")+"\u73E0\u5B9D"),n.ui.append(R("div",{class:"cab-title"},R("div",{class:"k"},"\u67DC \u53F0"),$e.nameEl)),n.ui.append(R("div",{class:"cab-money"},"\u91D1",R("b",{},mn(t.money)))),n.ui.append(R("div",{class:"iconbtn",style:{position:"absolute",right:"14px",top:"max(14px, env(safe-area-inset-top))"},onclick:a1},"\u22EF")),$e.labels=[];for(let a=0;a<9;a++){let l=$e.items.find(h=>h.data.slot===a),c=R("div",{class:"slot-label"});if(l){let h=Fn[l.data.grade];c.append(R("span",{class:"g"},l.data.unique?"\u5B64":h.seal),l.data.name)}else c.append(R("span",{style:{opacity:.35}},"\u7A7A"));n.ui.append(c),$e.labels.push(c)}let o=(t.haul||[]).length;if(n.ui.append(R("div",{class:"bottombar"},R("button",{class:"btn",onclick:()=>{Me.click(),n.goto("compare")}},"\u54C1\u76F8"),R("button",{class:"btn brass",onclick:()=>{Me.click(),vm(n)}},"\u8D4C\u77F3"),o?R("button",{class:"btn brass",onclick:()=>{Me.click(),Zu(n,"cabinet")}},`\u5F00\u77F3 ${o}`):null,R("button",{class:"btn primary grow",onclick:()=>{Me.click(),n.goto("mine")}},"\u4E0B\u77FF"))),t.shopName||setTimeout(()=>nd(!1),500),e.focus){let a=$e.items.find(l=>l.data.id===e.focus);a&&(a.pop=1,Me.sparkle())}this.placeLabels()},placeLabels(){let n=new M;$e.camera.updateMatrixWorld();for(let e=0;e<9;e++){let t=td(e);n.set(t.x,t.y-.52,.3).project($e.camera);let i=$e.labels[e];i.style.left=(n.x+1)/2*$e.ctx.w+"px",i.style.top=(1-n.y)/2*$e.ctx.h+"px"}},down(n){$e.down=n},up(n){if(!$e.down)return;let e=Math.hypot(n.x-$e.down.x,n.y-$e.down.y);if($e.down=null,e>10||$e.menuEl){$e.menuEl&&($e.menuEl.remove(),$e.menuEl=null);return}let t=new pn;t.setFromCamera(new ce(n.nx,n.ny),$e.camera);let i=new M;t.ray.intersectPlane(new fn(new M(0,0,1),0),i);let s=null,r=.45;for(let o of $e.items){let a=i.distanceTo(o.base);a<r&&(r=a,s=o)}s&&r1(s)},update(n,e){for(let t of $e.items){let i=$e.focus===t;t.holder.rotation.y=e*.35+t.phase,t.pop&&(t.pop=Math.max(0,t.pop-n*.6));let s=i?1.35:1+(t.pop||0)*.3;t.cur=(t.cur||1)+(s-(t.cur||1))*Math.min(1,n*6),t.holder.scale.setScalar(Uu(t.data)*t.cur),t.pc.update($e.camera)}},resize(n,e){$e&&($e.camera.aspect=n/e,$e.camera.updateProjectionMatrix(),this.placeLabels())},exit(){for(let n of $e.items)n.pc.dispose()}},Lm=l1;var Fe=null,c1={round:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><circle cx="22" cy="22" r="18"/><path d="M22 12l7 3 3 7-3 7-7 3-7-3-3-7 3-7z"/><path d="M22 4l0 8M40 22h-8M22 40v-8M4 22h8M9 9l6 6M35 9l-6 6M35 35l-6-6M9 35l6-6"/></svg>',oval:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><ellipse cx="22" cy="22" rx="13" ry="19"/><path d="M22 12l5 4 2 6-2 6-5 4-5-4-2-6 2-6z"/><path d="M22 3v9M22 41v-9M9 22h6M35 22h-6"/></svg>',emerald:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><path d="M14 4h16l8 8v20l-8 8H14l-8-8V12z"/><path d="M16 9h12l5 5v16l-5 5H16l-5-5V14z"/><path d="M18 14h8l2 2v12l-2 2h-8l-2-2V16z"/></svg>',princess:'<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><rect x="5" y="5" width="34" height="34"/><rect x="13" y="13" width="18" height="18"/><path d="M5 5l8 8M39 5l-8 8M39 39l-8-8M5 39l8-8M22 5v8M22 39v-8M5 22h8M39 22h-8"/></svg>'};function h1(n,e,t){let i=Gn(Nt(n.planes)),s=Gn(Nt(e)),r=new M;s.forEach(u=>r.add(u)),r.multiplyScalar(1/s.length);let o=[],a=[[0,0,0],[Math.PI/2,0,0],[-Math.PI/2,0,0],[Math.PI,0,0],[0,0,Math.PI/2],[0,0,-Math.PI/2]];for(let u of a)for(let f=0;f<4;f++)o.push(new Ce().makeRotationFromEuler(new Gt(u[0],f*Math.PI/4,u[2])));let l=Bn(t);for(let u=0;u<40;u++)o.push(new Ce().makeRotationFromEuler(new Gt(l()*6.28,l()*6.28,l()*6.28)));let c={s:0},h=i.map(u=>u.clone()),d=(u,f)=>{for(let v=0;v<i.length;v++)h[v].copy(i[v]).applyMatrix4(u);let p=zp(h,e,f);p>c.s&&(c={s:p,R:u.clone(),c:f.clone()})};for(let u of o)d(u,r);for(let u=0;u<60;u++){let f=1-u/60,p=c.R.clone().multiply(new Ce().makeRotationFromEuler(new Gt((l()-.5)*.3*f,(l()-.5)*.3*f,(l()-.5)*.3*f))),v=c.c.clone().add(new M(l()-.5,l()-.5,l()-.5).multiplyScalar(.12*f));d(p,v)}return c.s*=.985,c}function Nm(n){Fe.cutId=n;for(let[r,o]of Object.entries(Fe.cards))o.classList.toggle("on",r===n);let e=Fe.fits[n];Fe.ghost&&(Fe.spin.remove(Fe.ghost),Fe.ghost.geometry.dispose());let t=new Ce().makeTranslation(e.c.x,e.c.y,e.c.z).multiply(e.R).multiply(new Ce().makeScale(e.s,e.s,e.s)),i=Un(e.cut.planes,t);Fe.ghost=new Mo(kp(Nt(i)),new ds({color:15781774,transparent:!0,opacity:.9,depthTest:!1})),Fe.ghost.renderOrder=10,Fe.spin.add(Fe.ghost),Fe.ghostT=0;let s=Tt[Fe.sess.rough.species];Fe.stat.innerHTML="",Fe.stat.append(R("div",{class:"st"},R("div",{class:"v"},e.ct.toFixed(2),R("small",{},"ct")),R("div",{class:"l"},"\u6210\u54C1\u4F30\u91CD")),R("div",{class:"st"},R("div",{class:"v"},Math.round(e.yield*100),R("small",{},"%")),R("div",{class:"l"},"\u4FDD\u91CD\u7387")),R("div",{class:"st"},R("div",{class:"v"},(e.s*Ps*2).toFixed(1),R("small",{},"mm")),R("div",{class:"l"},"\u8170\u5F84"))),Fe.note.textContent=`${On[n].name} \xB7 ${On[n].note}${n==="emerald"&&s.name==="\u7956\u6BCD\u7EFF"?" \xB7 \u7956\u6BCD\u7EFF\u5C31\u8BE5\u5207\u7956\u6BCD\u7EFF\u5F62":""}`}var u1={bloom:!0,async enter(n){if(!n.session||!n.session.xtal){let u=Ts(4242,{force:new URLSearchParams(location.search).get("s")||"sapphire"}),f=Bn(u.seed*13+1),p=Xr(u.habit,f).map(g=>({...g,d:g.d*u.size*.8}));p=Un(p,new Ce().makeRotationFromEuler(new Gt(.4,.3,.2)));let v=ei(Nt(p));n.session={rough:u,crackInside:!1,xtal:p.map(g=>({n:g.n.toArray(),d:g.d,tier:g.tier})),xtalVol:v,roughCt:v*Math.pow(Ps,3)*.001*Tt[u.species].density/.2}}let e=n.session,t=e.xtal.map(u=>({n:new M(...u.n),d:u.d,tier:u.tier,polish:.7})),i=Pn(n,{cam:[0,1.6,6.2],look:[0,.35,0],floorY:-1,shadowR:1.2,keyI:55});Fe={ctx:n,sess:e,B:i,scene:i.scene,camera:i.camera,xtal:t},this.scene=i.scene,this.camera=i.camera,Fe.spin=new Ze,Fe.spin.position.y=.35,i.scene.add(Fe.spin);let s=e.rough;Fe.gem=new Rn(n.env,{species:s.species,sat:s.sat,clarity:s.clarity,seed:s.seed,planes:t});let r=Math.max(...Gn(Nt(t)).map(u=>u.length()));Fe.gem.setClarity(s.clarity,s.seed,r),s.rare==="galaxy"&&Fe.gem.setGalaxy(s.seed,r),e.crack&&Fe.gem.addCrack(new M(...e.crack.n),new M(...e.crack.c),e.crack.r),Fe.gem.mat.uniforms.uLight.value=.75,Fe.spin.add(Fe.gem.group),Fe.turn=new xn(Fe.spin,{yaw:.3,pitch:.3,auto:.35});let o=new me(new bt(1.05,1.15,.12,64),new Ke({color:1774352,roughness:.5,metalness:.2}));o.position.y=-.94,o.receiveShadow=!0,i.scene.add(o);let a=new me(new Ut(1.1,.025,8,96),new Ke({color:13215339,metalness:1,roughness:.3,envMap:n.env.metal}));a.rotation.x=Math.PI/2,a.position.y=-.88,i.scene.add(a);let l=Tt[s.species];Fe.fits={};for(let u of Object.keys(On)){let f=Ni(On[u].make()),p=h1(f,t,s.seed+u.length*31),v=ei(Nt(f.planes))*Math.pow(p.s,3);p.cut=f,p.yield=v/e.xtalVol,p.ct=v*Math.pow(Ps,3)*.001*l.density/.2,Fe.fits[u]=p}qt(n,2),n.ui.append(R("div",{class:"title",style:{top:"50px"}},R("div",{class:"k"},`${l.name} \xB7 \u539F\u6676 ${(e.roughCt||0).toFixed(2)} ct`)));let c=R("div",{class:"sheet",style:{paddingBottom:"0"}});Fe.stat=R("div",{class:"stat-row"}),Fe.note=R("div",{class:"hint",style:{position:"static",fontSize:"12.5px",color:"var(--text-2)",marginBottom:"10px",letterSpacing:"0.12em"}});let h=R("div",{class:"grid4"});Fe.cards={};let d=Object.keys(Fe.fits).sort((u,f)=>Fe.fits[f].ct-Fe.fits[u].ct)[0];for(let u of Object.keys(On)){let f=Fe.fits[u],p=R("div",{class:"card",onclick:()=>{Me.click(),Nm(u)}},R("div",{class:"ic",html:c1[u]}),R("div",{class:"nm"},On[u].name),R("div",{class:"pr"},f.ct.toFixed(2)+" ct"),u===d?R("span",{class:"tag"},"\u6700\u4FDD\u91CD"):null);Fe.cards[u]=p,h.append(p)}c.append(Fe.stat,Fe.note,h),n.ui.append(c),c.style.bottom="84px",n.ui.append(R("div",{class:"bottombar"},R("button",{class:"btn primary grow",onclick:()=>this.go()},"\u5F00\u59CB\u523B\u9762"))),Nm(s.species==="emerald"?"emerald":"round")},go(){Me.click();let n=Fe.fits[Fe.cutId];Fe.sess.cutId=Fe.cutId,Fe.sess.fit={R:n.R.elements.slice(),c:n.c.toArray(),s:n.s,ct:n.ct,yield:n.yield},Fe.ctx.goto("facet",{})},down(n){Fe.down=n,Fe.turn.start()},move(n){Fe.down&&(Fe.turn.move(n.x-Fe.down.x,n.y-Fe.down.y),Fe.down=n)},up(){Fe.down=null,Fe.turn.end()},update(n,e){Fe.turn.update(n),Fe.gem.update(Fe.camera),Fe.ghost&&(Fe.ghostT+=n,Fe.ghost.material.opacity=Math.min(.95,Fe.ghostT*2)*(.75+.2*Math.sin(e*3)))},resize(n,e){Fe&&Fe.B.resize(n,e)},exit(){Fe.gem.dispose()}},Dm=u1;var fe=null,d1=.82;function Um(){let n=0,e=0;for(let t of fe.live)n+=Math.min(1,fe.gem.polish[t]),e++;return e?n/e:0}function id(){let n=Um();return fe.fill.style.width=n*100+"%",fe.lab.textContent=Math.round(n*100)+"%",fe.doneBtn.disabled=n<.55,n>=.985&&!fe.done&&(fe.done=!0,Om()),n}async function Om(){Jt(0),fe.done=!0,fe.sess.polish=Um(),fe.sess.polishArr=fe.gem.polish.slice(),Me.sparkle(),wt(30),Bm("\u955C\u9762\u4E86","good"),fe.turn.auto=.6,await dt(900),fe.ctx.goto("setting",{})}function Bm(n,e=""){fe.hint.className="hint "+e,fe.hint.innerHTML=n}var Xc=new pn,Fm=new Ce;function f1(n,e){Xc.setFromCamera(new ce(n.nx,n.ny),fe.camera);let t=Xc.intersectObject(fe.gem.mesh,!1)[0];if(!t)return!1;Fm.copy(fe.gem.mesh.matrixWorld).invert();let i=t.point.clone().applyMatrix4(Fm),s=Math.round(fe.gem.mesh.geometry.getAttribute("fid").getX(t.face.a)),r=fe.gem.planes[s].n,o=.32,a=0;for(let l of fe.live){let c=fe.gem.planes[l];if(c.n.dot(r)<.35)continue;let h=Math.abs(c.n.dot(i)-c.d);if(h>o&&l!==s)continue;let d=l===s?1:1-h/o,u=fe.gem.polish[l];u>=1||(fe.gem.polish[l]=Math.min(1,u+e*2.6*d*(.5+fe.speed)),u<1&&fe.gem.polish[l]>=1&&(Me.tink(),fe.glint.emit(t.point,4,{speed:.4,up:.1,life:.5})),a++)}return a&&fe.gem.uploadPlanes(),fe.powder.emit(t.point,1,{speed:.3,up:.05,life:.9}),!0}var p1={bloom:!0,async enter(n){let e=new URLSearchParams(location.search);(!n.session||!n.session.facet)&&(n.session=sr(e.get("s")||"ruby",e.get("c")||"round"),n.session.facet=null);let t=n.session;t.facet||(t.facet=Kr(t));let i=Pn(n,{fov:34,cam:[0,1.6,7.6],look:[0,.25,0],floorY:-1.25,shadowR:1.1,keyI:60});fe={ctx:n,sess:t,B:i,scene:i.scene,camera:i.camera,speed:0,done:!1},this.scene=i.scene,this.camera=i.camera;let s=t.facet.planes.map(a=>({n:new M(...a.n),d:a.d,tier:a.tier})),r=t.rough;fe.spin=new Ze,fe.spin.position.y=.3,fe.spin.scale.setScalar(d1),i.scene.add(fe.spin),fe.gem=new Rn(n.env,{species:r.species,sat:r.sat,clarity:r.clarity,seed:r.seed,planes:s}),fe.gem.setClarity(r.clarity,r.seed,1),r.rare==="galaxy"&&fe.gem.setGalaxy(r.seed,1),t.crackLocal&&fe.gem.addCrack(new M(...t.crackLocal.n),new M(...t.crackLocal.c),t.crackLocal.r),fe.gem.polish=s.map(a=>a.tier==="xtal"||a.tier==="chip"?.5:.22),fe.gem.uploadPlanes(),fe.spin.add(fe.gem.group);let o=Nt(s);fe.live=[...new Set(o.faces.map(a=>a.pid))],fe.turn=new xn(fe.spin,{yaw:.4,pitch:.55,auto:.12,minP:-1.5,maxP:1.5}),fe.powder=new kt(i.scene,{max:160,size:.12,color:15920354,opacity:.5,drag:2.5,gravity:.6}),fe.glint=new kt(i.scene,{max:60,size:.3,color:16774888,additive:!0,opacity:1,drag:2}),qt(n,4),n.ui.append(R("div",{class:"title",style:{top:"52px"}},R("div",{class:"k"},"\u6C27\u5316\u94C8 \xB7 \u7F8A\u6BDB\u8F6E"))),fe.fill=R("div",{class:"fill"}),fe.lab=R("span",{},"0%"),n.ui.append(R("div",{class:"meter",style:{top:"82px"}},R("div",{class:"lab"},R("span",{},"\u955C\u9762"),fe.lab),R("div",{class:"bar"},fe.fill))),fe.hint=R("div",{class:"hint",style:{bottom:"100px"}}),n.ui.append(fe.hint),fe.doneBtn=R("button",{class:"btn primary grow",disabled:!0,onclick:()=>{Me.click(),Om()}},"\u5C31\u8FD9\u6837"),n.ui.append(R("div",{class:"bottombar"},fe.doneBtn)),Bm("\u5728\u5B9D\u77F3\u4E0A\u6765\u56DE\u64E6 \xB7 \u62D6\u7A7A\u767D\u5904\u7FFB\u8F6C<small>\u6BCF\u4E00\u9762\u90FD\u8981\u64E6\u5230\uFF0C\u80CC\u9762\u4E5F\u662F</small>"),id(),e.get("auto")&&(await dt(400),fe.gem.polish=fe.gem.polish.map((a,l)=>l%3?1:a),fe.gem.uploadPlanes(),id())},down(n){fe.down=n,fe.last=n,Xc.setFromCamera(new ce(n.nx,n.ny),fe.camera),fe.mode=Xc.intersectObject(fe.gem.mesh,!1).length?"rub":"turn",fe.mode==="turn"?fe.turn.start():(Jt(.5,1),fe.turn.auto=0)},move(n){if(!fe.down)return;let e=n.x-fe.last.x,t=n.y-fe.last.y;if(fe.last=n,fe.mode==="turn"){fe.turn.move(e,t);return}let i=Math.hypot(e,t);if(fe.speed=Qn(fe.speed*.8+i*.02,0,1.4),f1(n,Math.min(.05,i/600))){let s=id();Jt(.4+fe.speed*.6,.8+s*1.2)}else Jt(.1,1)},up(){fe.mode==="turn"&&fe.turn.end(),fe.mode==="rub"&&(Jt(0),fe.turn.auto=.12),fe.down=null,fe.mode=null,fe.speed=0},update(n){fe.turn.update(n),fe.gem.update(fe.camera),fe.powder.update(n),fe.glint.update(n)},resize(n,e){fe&&fe.B.resize(n,e)},exit(){Jt(0),fe.gem.dispose()}},km=p1;var ae=null;function zm(n,e,t){let i=Fn[e.grade],s=n.look?Tt[n.look.species]:null,r=ae.ctx.store.state,o=n.jade?Dc({zhong:n.jade.zhong,hue:n.jade.hue,green:t.pick.e.green,product:n.kind,metal:n.metal}):Rc({species:n.look.species,kind:n.kind,metal:n.metal});n.name=o;let a=Fc(n);return R("div",{class:"cert paper"},R("div",{class:"row1"},R("div",{class:"mini-seal"+(i.low?" low":"")},e.unique?"\u5B64":i.seal),R("div",{},R("div",{class:"nm"},o,e.unique?R("span",{class:"uniq-tag"},"\u5B64\u54C1"):null),R("div",{class:"meta"},n.jade?`${a.meta} \xB7 ${r.shopName?r.shopName+"\u73E0\u5B9D":"\u65E0\u540D\u94FA\u5B50"}`:`${m1[t.cutId]||""} \xB7 ${n.carat.toFixed(2)} ct \xB7 ${n.metal?di[n.metal].name:"\u88F8\u77F3"} \xB7 ${r.shopName?r.shopName+"\u73E0\u5B9D":"\u65E0\u540D\u94FA\u5B50"}`))),R("div",{class:"tx"},e.text),R("div",{class:"facts"},a.facts.map(([c,h])=>R("div",{},c,R("b",{},h)))),R("div",{class:"price"},R("span",{},"\u4F30\u4EF7"),R("b",{},mn(e.value)+" \u91D1")),R("div",{class:"acts"},R("button",{class:"btn",onclick:()=>g1(n)},"\u51FA\u552E"),R("button",{class:"btn primary",onclick:()=>x1(n)},"\u5165\u67DC")))}var m1={round:"\u5706\u5F62\u660E\u4EAE",oval:"\u692D\u5706",emerald:"\u7956\u6BCD\u7EFF\u5F62",princess:"\u516C\u4E3B\u65B9"};function g1(n){let e=ae.ctx.store.state;e.money+=n.value,ae.ctx.store.save(),Me.coin(),wt(20),Lt(ae.ctx.ui,`\u5356\u4E86 ${mn(n.value)} \u91D1`),ae.ctx.session=null,setTimeout(()=>ae.ctx.goto("cabinet",{}),700)}function x1(n){let e=ae.ctx.store.state,t=new Set(e.pieces.map(s=>s.slot)),i=0;for(;t.has(i)&&i<9;)i++;if(i>=9){Lt(ae.ctx.ui,"\u67DC\u5B50\u6EE1\u4E86\uFF0C\u5148\u5356\u4E00\u4EF6",!0);return}e.pieces.push({...n,slot:i}),ae.ctx.store.save(),Me.drop(),ae.ctx.session=null,ae.ctx.goto("cabinet",{focus:n.id})}var v1={bloom:!0,async enter(n){let e=new URLSearchParams(location.search);if((!n.session||!n.session.pick)&&e.get("jade")){let v=n.session=da(+(e.get("seed")||21)),g=e.get("k")||"bangle",m=new M(...v.cut.n),_=yi(g,m,m.clone().multiplyScalar(v.cut.d));v.pick={kind:g,M:_.elements.slice(),e:rr(v.jade,v.fieldB,g,_)},v.jpolish=+(e.get("pol")||.97),v.shapeQ=1}if(n.session&&n.session.pick)return this.enterJade(n);(!n.session||!n.session.facet)&&(n.session=sr(e.get("s")||"sapphire",e.get("c")||"round"),e.get("rare")&&(n.session.rough.rare="galaxy"),n.session.facet=Kr(n.session,+(e.get("err")||.01)),n.session.polish=+(e.get("pol")||.98),n.session.piece={kind:e.get("k")||"ring",metal:e.get("m")||"gold",prongs:4});let t=n.session,i=n.store.state,s=new un;s.background=Qi([[0,"#0a0708"],[.5,"#0d090a"],[1,"#030202"]],4,512,[{x:.5,y:.36,r:.42,color:"rgba(110,60,50,0.22)"}]);let r=new St(30,n.w/n.h,.05,80);ae={ctx:n,sess:t,scene:s,camera:r},this.scene=s,this.camera=r;let o=ha(t.facet.planes.map(v=>({n:new M(...v.n),d:v.d,tier:v.tier}))),a={species:t.rough.species,sat:t.rough.sat,clarity:t.rough.clarity,seed:t.rough.seed,rare:t.rough.rare,crackInside:t.crackInside,crackSevere:t.crackSevere,tierErr:t.facet.tierErr,polish:t.polish??.9,carat:t.facet.carat,metal:t.piece&&t.piece.metal,kind:t.piece?t.piece.kind:"loose"},l=Ac(a);ae.judge=l;let c=Zp(t,o,l,i.shopName);ae.data=c,ae.piece=oa(n,c);let h=new Ze;h.add(ae.piece.group),h.position.y=c.kind==="pendant"?.75:.62,s.add(h),ae.turn=new xn(h,{yaw:-.6,pitch:.1,auto:.35,minP:-.5,maxP:.8});let d=new Ke({map:Gr("#2a0d14",[2,1]),color:16777215,roughness:.95}),u=new me(new bt(.8,.86,.3,64),d);u.position.y=c.kind==="pendant"?-.75:.62-(8.6+1.7)*Fu-.15,u.visible=c.kind!=="pendant",u.receiveShadow=!0,s.add(u);let f=new me(new Ut(.81,.016,8,96),new Ke({color:13215339,metalness:1,roughness:.3,envMap:n.env.metal}));f.rotation.x=Math.PI/2,f.position.y=u.position.y+.15,f.visible=u.visible,s.add(f);let p=Qo(.7,.6);p.position.y=u.position.y+.152,s.add(p),c.kind==="pendant"&&(p.visible=!1),ae.hemi=new ci(9075304,722951,0),ae.key=new hi(16773340,0,25,.42,.7,1.3),ae.key.position.set(-2.5,6.5,3.5),ae.key.target.position.set(0,.4,0),ae.key.castShadow=!0,ae.key.shadow.mapSize.set(1024,1024),ae.key.shadow.bias=-4e-4,ae.rimL=new Zn(11059424,0),ae.rimL.position.set(3,3,-4),s.add(ae.hemi,ae.key,ae.key.target,ae.rimL),ae.piece.gem.mat.uniforms.uLight.value=0,ae.envI=ae.piece.jw?ae.piece.jw.mat.envMapIntensity:1,ae.piece.jw&&(ae.piece.jw.mat.envMapIntensity=0),r.position.set(0,2.6,19),r.lookAt(0,.2,0),qt(n,6),ae.seal=R("div",{class:"seal"+(Fn[l.grade].low?" low":"")},l.unique?"\u5B64":Fn[l.grade].seal),Object.assign(ae.seal.style,{top:"92px",left:"auto",right:"18px",marginLeft:"0",width:"84px",height:"84px",fontSize:"50px"}),n.ui.append(ae.seal),ae.banner=R("div",{class:"unique-banner"},"\u4E16\u4E0A\u53EA\u6B64\u4E00\u9897"),n.ui.append(ae.banner),ae.cert=zm(c,l,t),n.ui.append(ae.cert),this.play()},enterJade(n){let e=n.session,t=n.store.state,i=new un;i.background=Qi([[0,"#07090a"],[.5,"#0a0c0b"],[1,"#020303"]],4,512,[{x:.5,y:.36,r:.42,color:"rgba(60,90,70,0.2)"}]);let s=new St(30,n.w/n.h,.05,80);ae={ctx:n,sess:e,scene:i,camera:s,jade:!0},this.scene=i,this.camera=s;let r=e.pick.e,o=Jr({zhong:e.jade.zhong,hue:e.jade.hue,green:r.green,cotton:r.cotton,cracked:r.cracked||(e.shapeQ??1)<.9,polish:e.jpolish??1,shape:e.shapeQ??1,product:e.pick.kind,metal:e.pick.kind==="cabochon"?"gold":null});ae.judge=o;let a=jp(e,o,t.shopName);ae.data=a,ae.piece=oa(n,a);let l=a.kind,c=l==="bangle"?1:l==="buckle"?.78:.62,h=new Ze,d=-.41;ae.piece.group.scale.setScalar(c),l==="cabochon"?(ae.piece.group.rotation.x=.3,h.position.y=d+2.25*c*.96):h.position.y=d+c*1.01,h.add(ae.piece.group),i.add(h),ae.turn=new xn(h,{yaw:-.5,pitch:0,auto:.3,minP:-.4,maxP:.5});let u=new Ke({map:Gr("#0e2418",[2,1]),color:16777215,roughness:.95}),f=new me(new bt(.8,.86,.3,64),u);f.position.y=d-.15,f.receiveShadow=!0,i.add(f);let p=new me(new Ut(.81,.016,8,96),new Ke({color:13215339,metalness:1,roughness:.3,envMap:n.env.metal}));p.rotation.x=Math.PI/2,p.position.y=d,i.add(p);let v=Qo(.7,.6);v.position.y=d+.002,i.add(v),ae.hemi=new ci(9083528,722951,0),ae.key=new hi(16773340,0,25,.42,.7,1.3),ae.key.position.set(-2.5,6.5,3.5),ae.key.target.position.set(0,.4,0),ae.key.castShadow=!0,ae.key.shadow.mapSize.set(1024,1024),ae.key.shadow.bias=-4e-4,ae.rimL=new Zn(11059424,0),ae.rimL.position.set(3,3,-4),i.add(ae.hemi,ae.key,ae.key.target,ae.rimL),ae.piece.gem.mat.uniforms.uLight.value=0,ae.camEnd={p:new M(0,1.5,9.4),ly:h.position.y-.78},s.position.set(0,2.6,19),s.lookAt(0,.2,0),qt(n,5,es),ae.seal=R("div",{class:"seal"+(Fn[o.grade].low?" low":"")},o.unique?"\u5B64":Fn[o.grade].seal),Object.assign(ae.seal.style,{top:"92px",left:"auto",right:"18px",marginLeft:"0",width:"84px",height:"84px",fontSize:"50px"}),n.ui.append(ae.seal),ae.banner=R("div",{class:"unique-banner"},"\u4E16\u4E0A\u53EA\u6B64\u4E00\u4EF6"),n.ui.append(ae.banner),ae.cert=zm(a,o,e),n.ui.append(ae.cert),this.play()},async play(){await dt(500),Me.reveal();let n=ae.data.kind==="pendant",e=ae.camera.position.clone(),t=ae.camEnd?ae.camEnd.p:n?new M(0,1,5.4):new M(0,2.8,8.2),i=ae.camEnd?ae.camEnd.ly:n?.3:.95,s=ae.piece.gem.mat.uniforms.uLight;await Dn(2.2,r=>{ae.key.intensity=48*r,ae.hemi.intensity=.22*r,ae.rimL.intensity=1.1*r,s.value=Math.min(1,r*1.3),ae.piece.jw&&(ae.piece.jw.mat.envMapIntensity=ae.envI*r),ae.camera.position.lerpVectors(e,t,r),ae.camera.lookAt(0,.2+(i-.2)*r,0)},An.inOut),await dt(250),ae.seal.classList.add("stamp"),Me.stamp(),wt(30),ae.judge.unique&&(await dt(500),ae.banner.classList.add("go"),Me.sparkle(),await dt(1600)),await dt(450),ae.cert.classList.add("show")},down(n){ae.down=n,ae.turn.start()},move(n){ae.down&&(ae.turn.move(n.x-ae.down.x,n.y-ae.down.y),ae.down=n)},up(){ae.down=null,ae.turn.end()},update(n){ae.turn.update(n),ae.piece.update(ae.camera)},resize(n,e){ae&&(ae.camera.aspect=n/e,ae.camera.updateProjectionMatrix())},exit(){ae.piece.dispose()}},Hm=v1;var Gm=[{z:.08,c:.12,n:.9,pol:.4,crack:!0,why:"\u8C46\u79CD \xB7 \u53D1\u5E72 \xB7 \u6709\u88C2 \xB7 \u6CA1\u629B\u4EAE"},{z:.3,c:.3,n:.6,pol:.75,why:"\u7CEF\u79CD \xB7 \u98D8\u82B1 \xB7 \u68C9\u591A"},{z:.5,c:.5,n:.3,pol:.95,why:"\u7CEF\u51B0 \xB7 \u98D8\u7EFF \xB7 \u5C11\u68C9"},{z:.72,c:.8,n:.12,pol:1,why:"\u51B0\u79CD \xB7 \u9633\u7EFF \xB7 \u8D77\u5149"},{z:.93,c:1,n:0,pol:1,why:"\u73BB\u7483\u79CD \xB7 \u5E1D\u738B\u7EFF \xB7 \u8D77\u8367"}];function _1(){let n=yi("cabochon",new M(0,0,1),new M(.02,.03,0));Gm.forEach((e,t)=>{let i=[.05,.25,.45,.7,.9][t],s=[[0,.2,0],[.4,.15,.2],[-.4,.15,-.2],[0,.35,0]].map(l=>new M(...l).applyMatrix4(n).toArray()),r=null,o=9;for(let l=0;l<40;l++){let c=ti(9100+t*7+l*131,{zhong:e.z,hue:"green",colorAmt:e.c,cotton:e.n}),h=Es(c,s).green,d=Math.abs(h-i);if(d<o&&(o=d,r=c),d<.06)break}r.crack=e.crack?{n:[.62,.3,.72],d:0,r:1}:null;let a=new ws(st.ctx.env,r,{kind:"cabochon",mm:9,toRough:n,polish:e.pol});a.group.position.set(eo[t][0],eo[t][1]-.12,0),a.group.scale.setScalar(t===4?.58:.46),a.mesh.rotation.x=.95,st.scene.add(a.group),st.gems.push({group:a.group,mesh:a.mesh,update:l=>a.update(l),dispose:()=>a.dispose(),jade:!0})})}var st=null,Wm=[{sat:.42,clarity:.9,cloud:.38,polish:.42,pavErr:.12,crownErr:.05,why:"\u53D1\u7070 \xB7 \u96FE \xB7 \u6F0F\u5149 \xB7 \u7802\u75D5"},{sat:.66,clarity:.55,cloud:.14,polish:.72,pavErr:.07,crownErr:.03,why:"\u8272\u6DE1 \xB7 \u6709\u7455 \xB7 \u6697\u7A97"},{sat:.86,clarity:.3,cloud:0,polish:.93,pavErr:.03,crownErr:.01,why:"\u5E72\u51C0 \xB7 \u523B\u9762\u7565\u677E"},{sat:1,clarity:.12,cloud:0,polish:1,pavErr:.01,crownErr:0,why:"\u8272\u6B63 \xB7 \u5149\u8DDF\u7740\u8DD1"},{sat:1.08,clarity:0,cloud:0,polish:1,pavErr:0,crownErr:0,why:"\u6EE1\u9762\u662F\u706B"}],eo=[[-.82,1.22],[.82,1.22],[-.82,-.3],[.82,-.3],[0,-1.82]];function Vm(n){for(let i of st.gems)st.scene.remove(i.group),i.dispose();if(st.gems=[],n==="jade"){_1();return}let e=n==="emerald"?"emerald":"round",t=Ni(On[e].make());Wm.forEach((i,s)=>{let r=t.planes.map(l=>{let c=l.d;return l.tier.startsWith("pav")?c+=i.pavErr:l.tier!=="girdle"&&(c+=i.crownErr*(l.tier==="table"?-1:1)),{...l,d:c}}),o=n==="diamond"?[.62,.4,.22,.08,0][s]:i.sat,a=new Rn(st.ctx.env,{species:n,sat:o,clarity:i.clarity,cloud:i.cloud,seed:11+s,planes:r});a.setPolishAll(i.polish),a.group.position.set(eo[s][0],eo[s][1],0),a.group.scale.setScalar(s===4?.62:.48),a.mesh.rotation.x=.85,st.scene.add(a.group),st.gems.push(a)}),st.cut=e}function sd(){for(let e of st.labelEls)e.remove();st.labelEls=[];let n=new M;st.camera.updateMatrixWorld(),(st.species==="jade"?Gm:Wm).forEach((e,t)=>{let i=Fn[t];n.set(eo[t][0],eo[t][1]-(t===4?.7:.56),0).project(st.camera);let s=R("div",{class:"cmp-label",style:{left:(n.x+1)/2*st.ctx.w+"px",top:(1-n.y)/2*st.ctx.h+"px",opacity:st.blind?0:1}},R("span",{class:"s"+(i.low?" low":"")},i.seal),R("div",{style:{fontSize:"11px",color:"var(--text-2)",letterSpacing:"0.12em",marginTop:"6px",whiteSpace:"nowrap"}},e.why));st.ctx.ui.append(s),st.labelEls.push(s)})}var y1={bloom:!0,async enter(n){let e=new un;e.background=Qi([[0,"#0b0909"],[1,"#040303"]],4,512,[{x:.5,y:.45,r:.6,color:"rgba(80,64,50,0.25)"}]);let t=new St(30,n.w/n.h,.1,60);t.position.set(0,.6,12.6),t.lookAt(0,-.3,0),st={ctx:n,scene:e,camera:t,gems:[],labelEls:[],blind:!1,species:new URLSearchParams(location.search).get("s")||"ruby"},this.scene=e,this.camera=t,Vm(st.species),n.ui.append(R("div",{class:"cab-title"},R("div",{class:"k"},"\u54C1 \u76F8 \u5BF9 \u7167"),R("div",{class:"h",style:{fontSize:"17px"}},"\u540C\u4E00\u5757\u6599 \xB7 \u4E94\u79CD\u4E0B\u573A")));let i=R("div",{class:"tabs"});st.tabEls={};for(let s of[...Gp,"jade"]){let r=R("span",{class:"t"+(s===st.species?" on":""),onclick:()=>{Me.click(),st.species=s,Vm(s),sd(),Object.entries(st.tabEls).forEach(([o,a])=>a.classList.toggle("on",o===s))}},s==="jade"?"\u7FE1\u7FE0":Tt[s].name);st.tabEls[s]=r,i.append(r)}n.ui.append(i),st.blindBtn=R("button",{class:"btn",onclick:()=>{Me.click(),st.blind=!st.blind,st.blindBtn.textContent=st.blind?"\u63ED\u6653":"\u76F2\u770B",st.labelEls.forEach(s=>{s.style.opacity=st.blind?0:1})}},"\u76F2\u770B"),n.ui.append(R("div",{class:"bottombar"},R("button",{class:"btn",onclick:()=>{Me.click(),n.goto("cabinet")}},"\u56DE\u67DC\u53F0"),st.blindBtn)),sd()},update(n,e){st.gems.forEach((t,i)=>{t.jade?t.group.rotation.y=Math.sin(e*.5+i)*.5:t.mesh.rotation.y=e*.3+i*.4,t.update(st.camera)})},resize(n,e){st&&(st.camera.aspect=n/e,st.camera.updateProjectionMatrix(),sd())},exit(){for(let n of st.gems)n.dispose()}},Xm=y1;var B=null,M1={window:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M5 27l10-10"/><circle cx="20" cy="12" r="5" fill="currentColor" fill-opacity=".18"/><path d="M17 9l6 6M20 7v10M15 12h10"/></svg>',torch:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M6 22l8-8 4 4-8 8z" fill="currentColor" fill-opacity=".18"/><path d="M18 14l6-6M20 6l6 6M24 4l1 1M27 8l1 1M22 2l1 1"/></svg>',saw:'<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><circle cx="16" cy="16" r="10" fill="currentColor" fill-opacity=".12"/><circle cx="16" cy="16" r="2"/><path d="M16 4l2 3M28 16l-3 2M16 28l-2-3M4 16l3-2M24.5 7.5l-1 3.4M24.5 24.5l-3.4-1M7.5 24.5l1-3.4M7.5 7.5l3.4 1"/></svg>'};function Jm(n,e=""){B.hint.className="hint "+e,B.hint.innerHTML=n}function rd(n){B.tool=n;for(let[e,t]of Object.entries(B.toolEls))t.classList.toggle("on",e===n);Jm(n==="window"?"\u5728\u76AE\u4E0A\u6765\u56DE\u64E6 \xB7 \u5F00\u4E2A\u7A97\u770B\u770B":n==="torch"?"\u6309\u4F4F\u77F3\u5934 \xB7 \u6253\u706F\u770B\u79CD\u6C34<small>\u5149\u6655\u8D8A\u5927\u8D8A\u4EAE\uFF0C\u79CD\u8D8A\u8001</small>":"\u5728\u5C4F\u5E55\u4E0A\u5212\u4E00\u6761\u7EBF \xB7 \u6CBF\u7EBF\u4E0B\u5200<small>\u53EA\u6709\u4E00\u5200</small>")}var qc=new pn;function od(n){qc.setFromCamera(new ce(n.nx,n.ny),B.camera);let e=qc.intersectObject(B.mesh,!1)[0];if(!e)return null;let t=B.inner.worldToLocal(e.point.clone());return{point:e.point,lp:t,ln:e.face.normal.clone()}}function qm(n){let e=n.lp.clone().addScaledVector(n.ln,-.03);B.field.carve(e,.15,.3,B.n++%50),B.dirty=!0;let t=n.ln.clone().transformDirection(B.inner.matrixWorld);B.dust.emit(n.point,2,{speed:.7,up:.2,life:1.1,dir:t}),Math.random()<.3&&B.water.emit(n.point,2,{speed:1.5,up:.4,life:.6,dir:t})}function b1(n,e){let t=u=>{qc.setFromCamera(new ce(u.nx,u.ny),B.camera);let f=new fn().setFromNormalAndCoplanarPoint(B.camera.getWorldDirection(new M).negate(),B.spin.position),p=new M;return qc.ray.intersectPlane(f,p),p},i=t(n),s=t(e),r=i.clone().add(s).multiplyScalar(.5),o=s.clone().sub(i).normalize(),a=r.clone().sub(B.camera.position).normalize(),l=new M().crossVectors(o,a).normalize(),c=B.inner.getWorldQuaternion(new Pt).invert(),h=l.clone().applyQuaternion(c),d=B.inner.worldToLocal(r.clone());return{n:h,d:h.dot(d),nW:l,mid:r,L:o}}async function Ym(n){if(Math.abs(n.d)>B.field.R0*.75){Lt(B.ctx.ui,"\u6CA1\u5207\u5230\u77F3\u5934",!0);return}B.cutting=!0,B.toolsEl.style.display="none",Jm(""),B.turn.auto=0;let e=new me(new bt(2.2,2.2,.025,96),new Ke({color:12106948,metalness:1,roughness:.22,envMap:B.ctx.env.metal})),t=new me(new bt(.4,.4,.08,32),new Ke({color:2763310,metalness:.8,roughness:.4})),i=new Ze;i.add(e,t),B.inner.add(i),i.quaternion.setFromUnitVectors(new M(0,1,0),n.n);let s=new M(0,1,0).applyQuaternion(B.inner.getWorldQuaternion(new Pt).invert()),r=s.sub(n.n.clone().multiplyScalar(s.dot(n.n))).normalize(),o=n.n.clone().multiplyScalar(n.d);gn(1,1),wt(30),await Dn(2.4,x=>{i.position.copy(o).addScaledVector(r,3.6-x*3.6),e.rotation.y+=.5;let b=o.clone().addScaledVector(r,1.4-x*2.4);if(x>.1&&x<.95){let L=B.inner.localToWorld(b.clone());B.sparks.emit(L,2,{speed:3,up:.6,life:.4}),B.water.emit(L,3,{speed:2.2,up:1,life:.7})}},An.linear),gn(0),Me.crack(),wt(60),B.inner.remove(i);let a=B.field.clone();a.clipPlane(n.n,n.d,!0),a.depth=B.field.depth,a.R0=B.field.R0;let l=B.field.clone();l.clipPlane(n.n,n.d,!1),l.depth=B.field.depth,l.R0=B.field.R0,B.halfA=new me(Qr(a),B.mat),B.halfB=new me(Qr(l),B.mat);for(let x of[B.halfA,B.halfB])x.castShadow=!0,x.receiveShadow=!0,B.inner.add(x);B.mesh.visible=!1,B.ctx.session.cut={n:n.n.toArray(),d:n.d},B.ctx.session.fieldB=l;let c=B.turn,h=c.yaw,d=c.pitch,u=0,f=.12;c.vy=0,c.vp=0;let p=new Pt().setFromEuler(new Gt(f,u,0,"XYZ")),g=B.camera.position.clone().sub(B.spin.position).normalize().applyQuaternion(p.clone().invert()).clone().add(new M(.18,.12,0)).normalize(),m=new Pt().setFromUnitVectors(n.n.clone().negate(),g),_=B.inner.quaternion.clone();B.splitting=!0;let T=B.camera.position.clone(),y=new M(0,1.1,7.4),A=new M(0,.15,0),w=new M(0,.02,0);await Dn(1.6,x=>{B.camera.position.lerpVectors(T,y,x),B.camera.lookAt(A.clone().lerp(w,x)),c.yaw=h+(u-h)*x,c.pitch=d+(f-d)*x,B.inner.quaternion.slerpQuaternions(_,m,x),B.halfA.position.copy(n.n).multiplyScalar(x*1.6),B.halfA.visible=x<.6},An.inOut),B.splitting=!1,B.halfA.visible=!1,E1(n)}function S1(n){let e=n.n,t=new M(1,0,0);Math.abs(e.x)>.8&&t.set(0,1,0);let i=t.sub(e.clone().multiplyScalar(t.dot(e))).normalize(),s=new M().crossVectors(e,i),r=[],o=e.clone().multiplyScalar(n.d);for(let a=-14;a<=14;a++)for(let l=-14;l<=14;l++){let c=o.clone().addScaledVector(i,a*.09).addScaledVector(s,l*.09);B.field.sample(c.x,c.y,c.z)>.15&&r.push([c.x,c.y,c.z])}return Es(B.rough,r)}async function E1(n){let e=S1(n),t=B.rough,i=Wc(t,B.ctx.session.fieldB,{n:n.n.clone(),d:n.d});B.ctx.session.best=i;let s=Math.max(0,...Object.values(i).map(c=>c.e.fit>.985?c.e.value:0)),r=s/Math.max(1,t.ask),o=r>2.2?"\u5927\u6DA8":r>1.15?"\u6DA8\u4E86":r>.6?"\u5E73":"\u57AE\u4E86";B.ctx.session.verdict={word:o,est:s},Me[r>1.15?"reveal":"over"]();let a=R("div",{class:"unique-banner",style:{top:"19%",fontSize:"64px",color:r>1.15?"#f6e6c4":"#b9aea0",textShadow:r>1.15?"0 0 30px rgba(140,230,160,0.55), 0 0 80px rgba(40,140,80,0.5)":"0 0 20px rgba(0,0,0,0.8)"}},o);B.ctx.ui.append(a),requestAnimationFrame(()=>{a.style.animation="uniq 2.4s ease forwards"}),await dt(1500);let l=R("div",{class:"species-reveal"},R("div",{class:"nm",style:{fontSize:"26px"}},`${Lc(t.zhong)} \xB7 ${Nc(t.hue,e.green*.6+e.gmax*.4)}`),R("div",{class:"ds"},`\u68C9${e.cotton<.06?"\u5C11":e.cotton<.18?"\u4E2D":"\u591A"} \xB7 \u770B\u76AE\u4F30 ${mn(t.ask)} \u91D1 \xB7 \u5207\u5F00\u4F30 ${mn(s)} \u91D1`));l.style.top="15%",B.ctx.ui.append(l),requestAnimationFrame(()=>l.classList.add("on")),B.bottom.innerHTML="",B.bottom.append(R("button",{class:"btn primary grow pulse",onclick:()=>{Me.click(),B.ctx.goto("jadeplan",{})}},"\u53D6\u6599"))}var w1={bloom:!0,async enter(n,e={}){let t=new URLSearchParams(location.search),i=e.rough;(!i||i.kind!=="jade")&&(i=ti(+(t.get("seed")||(Date.now()/1e3|0)%1e5),t.get("jz")?{zhong:+t.get("jz"),colorAmt:+(t.get("jc")||.6),hue:t.get("jh")||"green"}:{})),n.session={jade:i};let s=Pn(n,{cam:[0,2.1,9.6],look:[0,.15,0],floorY:-1.25,shadowR:1.7,keyI:60});B={ctx:n,rough:i,B:s,scene:s.scene,camera:s.camera,tool:"window",n:1,torchUses:3,dim:0,dimT:0},this.scene=s.scene,this.camera=s.camera,B.field=Gc(i),B.mat=$r(i),B.spin=new Ze,B.spin.position.y=.05,B.inner=new Ze,B.spin.add(B.inner),s.scene.add(B.spin),B.mesh=new me(Qr(B.field),B.mat),B.mesh.castShadow=!0,B.mesh.receiveShadow=!0,B.inner.add(B.mesh),B.turn=new xn(B.spin,{yaw:.4,pitch:.2}),B.dust=new kt(s.scene,{max:160,size:.35,color:12102552,opacity:.3,drag:1.6,gravity:-.03}),B.water=new kt(s.scene,{max:200,size:.1,color:14213866,opacity:.6,drag:1,gravity:4}),B.sparks=new kt(s.scene,{max:80,size:.14,color:16767392,additive:!0,opacity:1,drag:2,gravity:3}),B.torchLight=new Yi(16774368,0,2.5,1.5),s.scene.add(B.torchLight),qt(n,1,es);let o=[ns[i.rind].name,i.songhua?"\u6709\u677E\u82B1":null,i.mang?"\u6709\u87D2\u5E26":null].filter(Boolean).join(" \xB7 ");n.ui.append(R("div",{class:"title",style:{top:"50px"}},R("div",{class:"k"},"\u7FE1\u7FE0\u6BDB\u6599"),R("div",{class:"sub",style:{marginTop:"6px"}},o))),B.hint=R("div",{class:"hint",style:{bottom:"196px"}}),n.ui.append(B.hint),B.lineSvg=R("div",{style:{position:"absolute",inset:"0",pointerEvents:"none"},html:'<svg width="100%" height="100%" style="position:absolute;inset:0"><line x1="0" y1="0" x2="0" y2="0" stroke="#ff5a4a" stroke-width="2" stroke-dasharray="6 5" opacity="0"/></svg>'}),n.ui.append(B.lineSvg),B.toolEls={},B.toolsEl=R("div",{class:"tools",style:{bottom:"92px"}});for(let[a,l,c]of[["window","\u64E6\u7A97","\u78E8\u6389\u4E00\u70B9\u76AE"],["torch","\u6253\u706F","\u4F59 3"],["saw","\u5207\u77F3","\u4E00\u5200\u5B9A\u751F\u6B7B"]]){let h=R("div",{class:"tool",onclick:()=>{Me.click(),!(a==="torch"&&B.torchUses<=0)&&rd(a)}},R("span",{html:M1[a]}),R("span",{},l),R("span",{class:"cnt"},c));B.toolEls[a]=h,B.toolsEl.append(h)}n.ui.append(B.toolsEl),B.bottom=R("div",{class:"bottombar"},R("button",{class:"btn",onclick:()=>{Me.click(),n.goto("cabinet")}},"\u5148\u4E0D\u5207")),n.ui.append(B.bottom),rd("window"),t.get("auto")&&this.autoplay(t.get("auto"))},async autoplay(n){await dt(500);for(let e=0;e<30;e++)qm({lp:new M(.15+Math.sin(e)*.08,.2+Math.cos(e*1.3)*.08,.95),ln:new M(0,0,1),point:new M});if(B.mesh.geometry.dispose(),B.mesh.geometry=Qr(B.field),B.dirty=!1,n==="torch"||n==="torchrind"){let e=n==="torch"?new M(.15,.2,.9):new M(-.35,.3,.86);B.mat.userData.u.uTorch.value.set(e.x,e.y,e.z,1),B.dimT=1;return}n==="cut"&&(await dt(300),Ym({n:new M(.15,.05,1).normalize(),d:.05}))},down(n){if(B.cutting)return;B.down=n,B.last=n,B.moved=0;let e=od(n);if(B.tool==="saw"){B.mode="line";return}if(B.tool==="torch"&&e){B.mode="torch",B.torchUses--,B.toolEls.torch.querySelector(".cnt").textContent=`\u4F59 ${B.torchUses}`,B.mat.userData.u.uTorch.value.set(e.lp.x,e.lp.y,e.lp.z,1),B.torchLight.position.copy(e.point).add(B.camera.position.clone().sub(e.point).normalize().multiplyScalar(.2)),B.torchLight.intensity=2,B.dimT=1,Me.click();return}if(B.tool==="window"&&e){B.mode="grind",Jt(.7,1.4);return}B.mode="turn",B.turn.start()},move(n){if(!B.down)return;let e=n.x-B.last.x,t=n.y-B.last.y;if(B.moved+=Math.hypot(e,t),B.last=n,B.mode==="turn")B.turn.move(e,t);else if(B.mode==="grind"){let i=performance.now();if(!B.lastG||i-B.lastG>40){B.lastG=i;let s=od(n);s&&qm(s)}}else if(B.mode==="line"){let i=B.lineSvg.querySelector("line");i.setAttribute("x1",B.down.x),i.setAttribute("y1",B.down.y),i.setAttribute("x2",n.x),i.setAttribute("y2",n.y),i.setAttribute("opacity",.9)}else if(B.mode==="torch"){let i=od(n);i&&(B.mat.userData.u.uTorch.value.set(i.lp.x,i.lp.y,i.lp.z,1),B.torchLight.position.copy(i.point).add(B.camera.position.clone().sub(i.point).normalize().multiplyScalar(.2)))}},up(n){B.down&&(B.mode==="turn"&&B.turn.end(),B.mode==="grind"&&Jt(0),B.mode==="torch"&&(B.mat.userData.u.uTorch.value.w=0,B.torchLight.intensity=0,B.dimT=0,B.torchUses<=0&&(B.toolEls.torch.style.opacity=.35,rd("window"))),B.mode==="line"&&(B.lineSvg.querySelector("line").setAttribute("opacity",0),B.moved>90&&Ym(b1(B.down,n))),B.down=null,B.mode=null)},update(n){B.turn.update(n),B.dim+=((B.dimT||0)-B.dim)*Math.min(1,n*7),B.B.key.intensity=60*(1-.86*B.dim),B.B.rim.intensity=1.2*(1-.6*B.dim),B.B.fill.intensity=.25*(1-.8*B.dim),B.dirty&&(!B.lastM||performance.now()-B.lastM>90)&&(B.lastM=performance.now(),B.mesh.geometry.dispose(),B.mesh.geometry=Qr(B.field),B.dirty=!1),B.dust.update(n),B.water.update(n),B.sparks.update(n)},resize(n,e){B&&B.B.resize(n,e)},exit(){Jt(0),gn(0),B.scene.traverse(n=>{n.geometry&&n.geometry.dispose()})}},$m=w1;var Y=null,Zm={bangle:.74,buckle:.82,cabochon:.95},T1={bangle:1.17,buckle:1,cabochon:1},A1={bangle:1.24,buckle:1.08,cabochon:1.08};function jm(n){Y.hint.innerHTML=n}function ad(n){Y.phase=n,n==="shape"?(jm("\u6309\u4F4F \xB7 \u7802\u8F6E\u6210\u578B<small>\u677E\u624B\u8BA9\u6C34\u51B7\u4E00\u51B7\uFF0C\u78E8\u592A\u4E45\u4F1A\u8D77\u706B\u88C2</small>"),Y.meterLab.textContent="\u6210\u578B"):(jm("\u5728\u7389\u4E0A\u6765\u56DE\u64E6 \xB7 \u629B\u51FA\u73BB\u7483\u5149<small>\u62D6\u7A7A\u767D\u5904\u53EF\u4EE5\u8F6C\u52A8</small>"),Y.meterLab.textContent="\u5149\u6CFD",Y.heatWrap.style.display="none",Y.doneBtn.style.display="")}function ld(){Y.done||(Y.done=!0,Jt(0),gn(0),Y.sess.shapeQ=Y.shapeQ,Y.sess.jpolish=Y.piece.polish(),Me.meet(),wt(20),setTimeout(()=>Y.ctx.goto("reveal",{}),650))}var R1={bloom:!0,async enter(n){let e=new URLSearchParams(location.search),t=n.session;if(!t||!t.pick){t=n.session=da(+(e.get("seed")||21));let h=e.get("k")||"bangle",d=new M(...t.cut.n),u=d.clone().multiplyScalar(t.cut.d),f=yi(h,d,u);t.pick={kind:h,M:f.elements.slice(),e:rr(t.jade,t.fieldB,h,f)}}let i=t.pick.kind,s=Pn(n,{fov:36,cam:[0,.75,8.6],look:[0,.35,0],floorY:-1.75,shadowR:1.5,keyI:64,keyPos:[-2.6,6.8,4.2]});this.scene=s.scene,this.camera=s.camera,Y={ctx:n,sess:t,kind:i,B:s,scene:s.scene,camera:s.camera,phase:"shape",shapeQ:1,heat:0,blank:1,grinding:!1},Y.piece=new ws(n.env,t.jade,{kind:i,mm:Cn[i].mm,toRough:new Ce().fromArray(t.pick.M),polish:0}),Y.piece.mat.uniforms.uBlank.value=1,Y.holder=new Ze,Y.holder.position.y=-.4,Y.holder.rotation.x=Math.PI/2-.22,Y.spinG=new Ze,Y.spinG.scale.setScalar(Zm[i]),Y.spinG.add(Y.piece.group),Y.holder.add(Y.spinG),Y.turn=new xn(Y.holder,{yaw:0,pitch:Math.PI/2-.22,minP:-.6,maxP:2.6}),Y.turn.update(0),s.scene.add(Y.holder);let r=new Ke({color:6119528,metalness:.85,roughness:.38,envMap:n.env.metal}),o=new Ke({color:9080470,metalness:.4,roughness:.9});Y.wheel=new Ze;let a=new me(new bt(.85,.85,.12,96,1),[o,r,r]);a.rotation.x=Math.PI/2;let l=new me(new bt(.22,.22,.2,32),new Ke({color:1908e3,metalness:.7,roughness:.4}));l.rotation.x=Math.PI/2;let c=new me(new Ut(.55,.018,6,64),r);c.position.z=.065,Y.disc=new Ze,Y.disc.add(a,l,c),Y.wheel.add(Y.disc),s.scene.add(Y.wheel),Y.wheelR=.85,Y.water=new kt(s.scene,{max:260,size:.09,color:14674158,opacity:.7,drag:1,gravity:5}),Y.slurry=new kt(s.scene,{max:160,size:.22,color:13161670,opacity:.35,drag:2,gravity:1.2}),Y.cloth=new kt(s.scene,{max:80,size:.25,color:16774886,opacity:.18,drag:2.5,gravity:-.1,additive:!0}),qt(n,3,es),n.ui.append(R("div",{class:"title",style:{top:"50px"}},R("div",{class:"k"},Cn[i].name))),Y.fill=R("div",{class:"fill",style:{width:"0%"}}),Y.meterLab=R("span",{},"\u6210\u578B"),Y.pct=R("span",{},"0%"),n.ui.append(R("div",{class:"meter",style:{top:"92px"}},R("div",{class:"lab"},Y.meterLab,Y.pct),R("div",{class:"bar"},Y.fill))),Y.heatFill=R("div",{class:"fill",style:{width:"0%",background:"linear-gradient(90deg,#5a7a9a,#e0a050,#ff4a3a)"}}),Y.heatWrap=R("div",{class:"meter",style:{top:"128px"}},R("div",{class:"lab"},R("span",{},"\u6E29\u5EA6"),R("span",{},"")),R("div",{class:"bar"},Y.heatFill)),n.ui.append(Y.heatWrap),Y.hint=R("div",{class:"hint",style:{bottom:"100px"}}),n.ui.append(Y.hint),Y.doneBtn=R("button",{class:"btn primary grow",onclick:()=>{if(Y.piece.polish()<.5){Lt(n.ui,"\u8FD8\u662F\u96FE\u7684\uFF0C\u518D\u64E6\u64E6",!0);return}Me.click(),ld()}},"\u5C31\u8FD9\u6837"),Y.doneBtn.style.display="none",n.ui.append(R("div",{class:"bottombar"},Y.doneBtn)),ad("shape"),e.get("pv")&&(Y.blank=0,Y.shapeDone=!0,Y.wheel.visible=!1,Y.piece.mat.uniforms.uBlank.value=0,Y.piece.setPolish(+e.get("pv")),ad("polish"),Y.turn.auto=.25,Y.lab=!0),e.get("auto")&&this.autoplay(e.get("auto"))},async autoplay(n){let e=n==="shape"?.45:0;for(Y.grinding=!0;Y.blank>e;)await dt(50),Y.heat=0;if(Y.grinding=!1,n==="shape")return;await dt(300);let t=n==="polish"?14:60;for(let i=0;i<t;i++){let s=i*.7;Y.piece.rubDir(new M(Math.cos(s),Math.sin(i*.37)*.3,Math.sin(s)).normalize(),.5,.35)}n==="done"&&ld()},down(n){if(Y.down=n,Y.last=n,Y.done)return;if(Y.phase==="shape"){Y.grinding=!0,gn(1,1);return}this.hitPiece(n)?(Y.mode="rub",Jt(.6,1.6)):(Y.mode="turn",Y.turn.start())},hitPiece(n){let e=new pn;e.setFromCamera(new ce(n.nx,n.ny),Y.camera);let t=e.intersectObject(Y.piece.mesh,!1)[0];return t?{point:t.point,local:Y.piece.mesh.worldToLocal(t.point.clone())}:null},move(n){if(!Y.down)return;let e=n.x-Y.last.x,t=n.y-Y.last.y;if(Y.last=n,Y.phase!=="polish")return;if(Y.mode==="turn"){Y.turn.move(e,t);return}let i=this.hitPiece(n);if(i&&Y.mode==="rub"){let s=Math.min(1,Math.hypot(e,t)/18);Y.piece.rubDir(i.local.clone().normalize(),.08*s+.012,.26),Math.random()<.5&&Y.cloth.emit(i.point,1,{speed:.3,up:.1,life:.6})}},up(){Y.mode==="turn"&&Y.turn.end(),Y.mode==="rub"&&Jt(0),Y.down=null,Y.mode=null,Y.phase==="shape"&&(Y.grinding=!1,gn(0))},update(n,e){Y.turn.update(n);let t=Y.kind;if(Y.phase==="shape"){Y.grinding?(Y.blank=Math.max(0,Y.blank-n*.14),Y.heat+=n*.32,Y.spinG.rotation.y+=n*2.6,Y.disc.rotation.z-=n*26,Y.heat>1&&!Y.burnt&&(Y.burnt=!0,Y.shapeQ=Math.max(.55,Y.shapeQ-.25),Me.crack(),wt(80),Lt(Y.ctx.ui,"\u8FC7\u70ED\u4E86 \xB7 \u8D77\u4E86\u4E00\u9053\u706B\u88C2",!0),Y.heat=.6)):(Y.heat=Math.max(0,Y.heat-n*.55),Y.disc.rotation.z-=n*26*.25,Y.spinG.rotation.y+=n*.3),Y.piece.mat.uniforms.uBlank.value=Y.blank;let i=Math.round((1-Y.blank)*100);Y.fill.style.width=i+"%",Y.pct.textContent=i+"%",Y.heatFill.style.width=Math.min(100,Y.heat*100)+"%",Y.blank<=0&&!Y.shapeDone&&(Y.shapeDone=!0,Y.grinding=!1,gn(0),Me.meet(),Dn(.9,s=>{Y.wheel.position.y=Y.wheelY0+s*3.2},An.in).then(()=>{Y.wheel.visible=!1}),ad("polish"))}else if(Y.phase==="polish"&&!Y.done){let i=Y.piece.polish(),s=Math.round(i*100);Y.fill.style.width=s+"%",Y.pct.textContent=s+"%",i>=.965&&!Y.lab&&ld()}if(!Y.shapeDone){let i=(A1[t]*Y.blank+T1[t]*(1-Y.blank))*Zm[t],s=Y.holder.position.y+i*Math.cos(.22)+.02;if(Y.wheelY0=s+Y.wheelR,Y.wheel.position.set(0,Y.wheelY0+(Y.grinding?0:.08),.1),Y.grinding){let r=new M(0,s,.2);Y.water.emit(r,3,{speed:2.2,up:1.2,life:.7,dir:new M(Math.random()<.5?1:-1,.3,.4)}),Math.random()<.6&&Y.slurry.emit(r,1,{speed:.6,up:.3,life:1.2})}}Y.water.update(n),Y.slurry.update(n),Y.cloth.update(n),Y.piece.update(Y.camera)},resize(n,e){Y&&Y.B.resize(n,e)},exit(){gn(0),Jt(0),Y.piece.dispose(),Y.scene.traverse(n=>{n.geometry&&n.geometry.dispose()})}},Km=R1;var n0={cabinet:Lm,mine:Tm,strip:rm,plan:Dm,facet:dm,polish:km,setting:xm,reveal:Hm,compare:Xm,jadecut:$m,jadeplan:Cm,jadeshape:Km},Ns=document.getElementById("app"),C1=document.getElementById("gl"),i0=document.getElementById("ui"),Qm=document.getElementById("cover"),fa=Tp(C1),_t={R:fa,renderer:fa.renderer,ui:i0,app:Ns,env:Cp(fa.renderer),w:1,h:1,session:null,store:wu,audio:bu,goto:s0,stage:null,stageName:""};window.__ctx=_t;function hd(){let n=Ns.getBoundingClientRect();_t.w=Math.max(1,n.width),_t.h=Math.max(1,n.height),fa.setSize(_t.w,_t.h),_t.stage&&_t.stage.resize&&_t.stage.resize(_t.w,_t.h)}window.addEventListener("resize",hd);var cd=!1;async function s0(n,e={},{fade:t=!0}={}){if(cd)return;cd=!0,t&&_t.stage&&(Qm.classList.add("on"),await dt(380)),_t.stage&&_t.stage.exit&&_t.stage.exit(),Lp(),Ec(),i0.innerHTML="";let i=n0[n];_t.stage=i,_t.stageName=n,hd(),await i.enter(_t,e),i.resize&&i.resize(_t.w,_t.h),Qm.classList.remove("on"),cd=!1}function Yc(n){let e=Ns.getBoundingClientRect();return{x:n.clientX-e.left,y:n.clientY-e.top,nx:(n.clientX-e.left)/e.width*2-1,ny:-((n.clientY-e.top)/e.height)*2+1,id:n.pointerId}}var Jc=null;Ns.addEventListener("pointerdown",n=>{if(Sc(),!n.target.closest("button, .card, .btn, .tool, .menu, .modal, .modal-mask, input, .iconbtn, .paper, .chip")){Jc=n.pointerId;try{Ns.setPointerCapture(n.pointerId)}catch{}_t.stage&&_t.stage.down&&_t.stage.down(Yc(n))}});Ns.addEventListener("pointermove",n=>{if(Jc!==n.pointerId){_t.stage&&_t.stage.hover&&_t.stage.hover(Yc(n));return}_t.stage&&_t.stage.move&&_t.stage.move(Yc(n))});var r0=n=>{Jc===n.pointerId&&(Jc=null,_t.stage&&_t.stage.up&&_t.stage.up(Yc(n)))};Ns.addEventListener("pointerup",r0);Ns.addEventListener("pointercancel",r0);for(let n of["pointerup","touchend","click","keydown"])window.addEventListener(n,()=>Sc(),{capture:!0,passive:!0});document.addEventListener("visibilitychange",()=>{document.hidden&&Ec()});var e0=performance.now();function o0(n){let e=Math.min(.05,(n-e0)/1e3);e0=n,Ip(e);let t=_t.stage;t&&(t.update&&t.update(e,n/1e3),t.scene&&t.camera&&fa.render(t.scene,t.camera,t.bloom!==!1)),requestAnimationFrame(o0)}Su();hd();async function P1(){try{await Promise.race([Promise.all(['400 16px "BS Serif"','600 16px "BS Serif"','400 16px "BS Brush"'].map(n=>document.fonts.load(n,"\u73E0\u5B9D"))),dt(2500)])}catch{}}var t0=new URLSearchParams(location.search),I1=n0[t0.get("stage")]?t0.get("stage"):"cabinet";P1().then(()=>s0(I1,{},{fade:!1})).then(()=>requestAnimationFrame(o0));})();
/*! Bundled license information:

three/build/three.core.js:
three/build/three.module.js:
  (**
   * @license
   * Copyright 2010-2026 Three.js Authors
   * SPDX-License-Identifier: MIT
   *)
*/
