declare @Input varchar(max) =
'#####
.####
.####
.####
.#.#.
.#...
.....

#####
##.##
.#.##
...##
...#.
...#.
.....

.....
#....
#....
#...#
#.#.#
#.###
#####

.....
.....
#.#..
###..
###.#
###.#
#####

.....
.....
.....
#....
#.#..
#.#.#
#####'

drop table if exists #Input
drop table if exists #Objects

;with i as
	(select o.ordinal Obj, rw.ordinal r, co.[value] c, substring(rw.[value], co.[value], 1) Val, max(rw.ordinal) over() MaxR, max(co.[value]) over() MaxC
		from string_split(replace(@Input, concat(char(13), char(10), char(13), char(10)), char(9)), char(9), 1) o
			cross apply string_split(replace(o.[value], char(10), ''), char(13), 1) rw
			cross apply generate_series(cast(1 as int), cast(len(rw.[value]) as int), cast(1 as int)) co
	)
select *
into #Input
from i
where Val = '#'

;with i as
	(select *
			, max(r) over(partition by Obj, c) ObjCMaxR
			, min(r) over(partition by Obj, c) ObjCMinR
		from #Input
	)
	, i1 as
	(select distinct Obj, c, ObjCMinR, ObjCMaxR, MaxR, MaxC, iif(max(ObjCMaxR) over(partition by Obj) = MaxR, 1, 0) IsKey
		from i
	)
select Obj, IsKey, c, iif(IsKey = 1, ObjCMaxR - ObjCMinR, ObjCMaxR - 1) Height, MaxC, MaxR
into #Objects
from i1

;with Fits as
	(select k.Obj K, l.Obj L
		from #Objects k
			inner join #Objects l on l.IsKey = 0
									and l.c = k.c
									and l.Height + k.Height <= k.MaxR - 2
		where k.IsKey = 1
		group by k.Obj, l.Obj, k.MaxC
		having count(*) = k.MaxC
	)
select count(*) Answer
from Fits