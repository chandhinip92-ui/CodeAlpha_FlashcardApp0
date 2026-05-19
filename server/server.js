import express from "express";
import mysql from "mysql2"; 
import cors from "cors";

const  app  = express();
app.use(cors());
app.use(express.json());

const db =mysql.createConnection({
host:"localhost",
user:"root",
password:"admin",
database:"flashcard"
});
db.connect((err) =>{
    if(err){
        console.log("DB Error:",err);
    } else {
        console.log("MySQL Connected");
    }
});

app.get("/flashcards",(req,res)=>{
    db.query("SELECT * from flashcards",(err,result) => {
        if(err) 
            return res.json(err);
        res.json(result);
    });
});

app.post("/flashcards",(req,res) =>{
    const{question, answer} =req.body;
    const sql ="Insert into flashcards (question ,answer) values (?,?)";
    db.query(sql, [question,answer], (err,result)=>{
        if(err)
            return res.json(err);
        res.json("Added");
    });
});

app.put("/flashcards/:id", (req,res) =>{
    const {question, answer} =req.body;
    const id =req.params.id;
    const sql ="update flashcards set question =?,answer =?  where id=?";
    db.query(sql,[question, answer,id],(err,result) =>{
        if(err)
            return res.json(err);
        res.json("Updated");
    });
});

app.delete("/flashcards/:id",(req,res) =>{
    const id =req.params.id;
    db.query("delete from flashcards where id=?",[id],(err,result)=>{
        if(err) 
            return res.json(err);
        res.json("Deleted");
    });
});

app.listen(2000,()=>{
    console.log("Server running on port 2000");
    
});