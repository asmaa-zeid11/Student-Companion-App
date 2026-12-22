// Run only under the isolated Firebase Emulator Suite.
const assert = require('node:assert/strict');
const id = 'demo-student-companion';
const host = '127.0.0.1';
const authUrl = 'http://'+host+':9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key';
const base = 'http://'+host+':8080/v1/projects/'+id+'/databases/(default)/documents/';
const storage = 'http://'+host+':9199/v0/b/'+id+'.firebasestorage.app/o';
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', 'base64');
const headers = token=>({Authorization:'Bearer '+token});
const json = {'Content-Type':'application/json'};
async function check(r,ok,label) {
  const result = await r;
  if(!ok.includes(result.status)) throw Error(label+' HTTP '+result.status+' '+(await result.text()).slice(0,160));
  console.log('PASS',label,result.status);
  return result;
}
async function signup(email) {
  const r=await check(fetch(authUrl,{method:'POST',headers:json,body:JSON.stringify({email,password:'DemoOnly12345',returnSecureToken:true})}),[200],'local sign-up');
  return r.json();
}
async function main(){
  assert.equal(process.env.FIRESTORE_EMULATOR_HOST,host+':8080');
  const a=await signup('test'+Date.now()+'@example.com');
  const b=await signup('other'+Date.now()+'@example.com');
  const uid=a.localId;
  const doc=base+'users/'+uid;
  const materialPath=encodeURIComponent('materials/abc.png');
  const material=storage+'/'+materialPath;
  const putMaterial=(token,owner)=>{
    const boundary='test-boundary-firebase';
    const metadata={name:'materials/abc.png',contentType:'image/png',metadata:{uploadedBy:owner}};
    const body=Buffer.concat([Buffer.from('--'+boundary+'\r\nContent-Type: application/json; charset=utf-8\r\n\r\n'+JSON.stringify(metadata)+'\r\n--'+boundary+'\r\nContent-Type: image/png\r\n\r\n'),png,Buffer.from('\r\n--'+boundary+'--\r\n')]);
    return fetch(storage+'?name='+materialPath,{method:'POST',headers:{...headers(token),'X-Goog-Upload-Protocol':'multipart','Content-Type':'multipart/related; boundary='+boundary},body});
  };
  await check(putMaterial(b.idToken,uid),[403],'deny forged material owner');
  await check(putMaterial(a.idToken,uid),[200],'upload owned material');
  await check(fetch(material,{headers:headers(b.idToken)}),[200],'signed-in peer reads material metadata');
  await check(fetch(material,{method:'DELETE',headers:headers(b.idToken)}),[403],'deny other material deletion');
  await check(fetch(material,{method:'DELETE',headers:headers(a.idToken)}),[200,204],'allow owner material deletion');
  const account={uid,email:a.email,name:'Test Student',department:'AI',level:'Level 4',photoUrl:''};
  const write=(fields,token=a.idToken)=>fetch(doc,{method:'PATCH',headers:{...json,...headers(token)},body:JSON.stringify({fields:Object.fromEntries(Object.entries(fields).map(([k,stringValue])=>[k,{stringValue}]))})});
  const photoPath='profile_photos/'+uid+'/'+'a'.repeat(32)+'.png';
  const encoded=encodeURIComponent(photoPath);
  const file=storage+'/'+encoded;
  const upload=(token,type='image/png',data=png)=>fetch(storage+'?name='+encoded,{method:'POST',headers:{...headers(token),'X-Goog-Upload-Protocol':'raw','Content-Type':type},body:data});
  const del=token=>fetch(file,{method:'DELETE',headers:headers(token)});
  await check(write(account),[200],'create owner profile');
  await check(write({...account,photoUrl:'data:image/png;base64,'+png.toString('base64')}),[403],'reject new inline photo');
  await check(write({...account,photoUrl:'https://example.org/photo'}),[403],'reject unrelated link');
  await check(upload(b.idToken),[403],'deny foreign upload');
  await check(upload(a.idToken,'text/plain'),[403],'deny incorrect type');
  await check(upload(a.idToken,'image/png',Buffer.alloc(200001)),[403],'deny oversized upload');
  const saved=await (await check(upload(a.idToken),[200],'upload PNG')).json();
  assert.ok(saved.downloadTokens);
  const url=file+'?alt=media&token='+saved.downloadTokens;
  await check(write({...account,photoUrl:url}),[200],'store Storage URL');
  await check(write({...account,photoUrl:url.replace(uid,b.localId)}),[403],'deny wrong owner in URL');
  await check(fetch(doc,{headers:headers(b.idToken)}),[403],'deny foreign profile read');
  const live=await (await check(fetch(doc,{headers:headers(a.idToken)}),[200],'load profile')).json();
  assert.equal(live.fields.photoUrl.stringValue,url);
  const photo=await check(fetch(url),[200],'resolve download URL');
  assert.deepEqual(Buffer.from(await photo.arrayBuffer()),png);
  await check(del(b.idToken),[403],'deny foreign delete');
  await check(write(account),[200],'remove link');
  await check(del(a.idToken),[200,204],'delete old object');
  await check(fetch(url),[403,404],'old link unavailable');
  const old={...account,photoUrl:'data:image/png;base64,'+png.toString('base64')};
  await check(write(old,'owner'),[200],'seed legacy profile locally');
  await check(write({...old,level:'Level 3'}),[200],'allow editing existing legacy profile');
  const next=await (await check(upload(a.idToken),[200],'migrate legacy PNG')).json();
  await check(write({...account,photoUrl:file+'?alt=media&token='+next.downloadTokens}),[200],'replace legacy data with URL');
  await check(write(account),[200],'clear test link');
  await check(del(a.idToken),[200,204],'clean up migration');
}
main().catch(e=>{console.error(e.message);process.exitCode=1;});
