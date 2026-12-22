const assert=require('node:assert/strict');
const id='demo-student-companion';
const base='http://127.0.0.1:8080/v1/projects/'+id+'/databases/(default)/documents/';
async function main(){
assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');
const r=await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:'demo@example.com',password:'LocalTestOnly123',returnSecureToken:true})});
const {localId:uid,idToken:token,email}=await r.json();
assert.ok(uid);
const headers={Authorization:'Bearer '+token,'Content-Type':'application/json'};
for(let i=1;i<=5;i++){const res=await fetch(base+'courses/course_0'+i,{headers});assert.equal(res.status,200);assert.ok((await res.json()).fields.name.stringValue)}
console.log('PASS course seeding and all five authenticated reads');
const write=async photoUrl=>(await fetch(base+'users/'+uid,{method:'PATCH',headers,body:JSON.stringify({fields:Object.fromEntries(Object.entries({name:'Test',uid,email,level:'Level 4',department:'AI',photoUrl}).map(([k,stringValue])=>[k,{stringValue}]))})})).status;
const url='https://firebasestorage.googleapis.com/v0/b/student-companion-4410f.firebasestorage.app/o/profile_photos%2F'+uid+'%2F'+'c'.repeat(32)+'.png?alt=media&token=demo-token';
assert.equal(await write(''),200);
assert.equal(await write(url),200);
assert.equal(await write(url.replace(uid,'other')),403);
assert.equal(await write(url.replace('student-companion-4410f','different')),403);
assert.equal(await write('data:image/png;base64,123'),403);
assert.equal(await write(''),200);
console.log('PASS profile URLs');
const second=await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:'second@example.com',password:'LocalTestOnly123',returnSecureToken:true})});
const {localId:other,idToken:otherToken}=await second.json();
assert.ok(other && other!==uid);
const h2={...headers,Authorization:'Bearer '+otherToken};
const fields=obj=>Object.fromEntries(Object.entries(obj).map(([k,v])=>[k,typeof v==='string'?{stringValue:v}:typeof v==='boolean'?{booleanValue:v}:v===null?{nullValue:null}:v]));
async function expect(path,method,code,h=headers,obj){
 const res=await fetch(base+path,{method,headers:h,body:obj?JSON.stringify({fields:fields(obj)}):undefined});
 assert.equal(res.status,code,method+' '+path+' '+res.status+' expected '+code);
}
const task={userId:uid,title:'Quiz',subject:'AI',deadline:{timestampValue:'2026-12-22T12:00:00Z'},isCompleted:false};
const lecture={id:'l',userId:uid,courseName:'AI',day:'Tuesday',time:'13:20',location:'202'};
for(const [path,item] of [['tasks/t',task],['lectures/l',lecture]]){
 await expect(path,'PATCH',200,headers,item);
 await expect(path,'GET',200);
 await expect(path,'GET',403,h2);
 await expect(path,'DELETE',403,h2);
 await expect(path,'PATCH',403,headers,{...item,userId:other});
}
await expect('tasks/t','PATCH',200,headers,{...task,isCompleted:true});
await expect('users/'+uid,'GET',403,h2);
await expect('courses/course_01','GET',403,{});
await expect('courses/course_01','PATCH',403,headers,{name:'fake'});
console.log('PASS personal records, task update, owner transfer denied, course access');
const path='chats/course_01/messages/m';
const msg={text:'Hello',imageUrl:null,senderId:uid,senderName:'Demo',type:'text'};
async function commit(p,obj,k,code){
 const res=await fetch(base.slice(0,-1)+':commit',{method:'POST',headers,body:JSON.stringify({writes:[{update:{name:'projects/'+id+'/databases/(default)/documents/'+p,fields:fields(obj)},updateTransforms:[{fieldPath:k,setToServerValue:'REQUEST_TIME'}]}]})});
 assert.equal(res.status,code,p+' returned '+res.status+' expected '+code);
}
await commit(path,msg,'createdAt',200);
await commit('chats/course_01',{lastMessage:'Hello'},'lastMessageAt',200);
await expect(path,'GET',200,h2);
await expect(path,'GET',403,{});
await commit(path+'2',{...msg,senderId:other},'createdAt',403);
await commit(path.replace('course_01','course_06'),msg,'createdAt',403);
await commit(path+'3',{...msg,text:'x'.repeat(2001)},'createdAt',403);
console.log('PASS text chat and preview, reject outsider, wrong room, forged UID, long message');
const material={id:'file1',title:'Lab',courseName:'AI',uploadedBy:uid,fileType:'pdf',fileUrl:url.replace('profile_photos%2F'+uid+'%2F'+'c'.repeat(32)+'.png','materials%2Ffile1.pdf')};
await expect('materials/file1','PATCH',403,h2,material);
await expect('materials/file1','PATCH',200,headers,material);
await expect('materials/file1','GET',200,h2);
await expect('materials/file1','DELETE',403,h2);
await expect('materials/file1','DELETE',200);
console.log('PASS materials owner controls');
}
main().catch(e=>{console.error(e.message);process.exitCode=1;});
