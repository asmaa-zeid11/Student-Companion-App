// Local demo data only. This script has no production endpoint.
const base = 'http://127.0.0.1:8080/v1/projects/demo-student-companion/databases/(default)/documents/courses/';
const names = ['Mobile Programming','Artificial Intelligence (AI)','Probability and Statistics','Cloud Computing','Calculus'];
async function seed() {
  for (const [index, name] of names.entries()) {
    const id = 'course_0' + (index + 1);
    const r = await fetch(base + id, {
      method: 'PATCH',
      headers: {'Content-Type': 'application/json', Authorization: 'Bearer owner'},
      body: JSON.stringify({fields: {name: {stringValue: name}}}),
    });
    if (!r.ok) throw Error('Start the local emulators first. HTTP ' + r.status);
    console.log(id, name);
  }
}
seed().catch(e=>{console.error(e.message); process.exitCode=1;});
